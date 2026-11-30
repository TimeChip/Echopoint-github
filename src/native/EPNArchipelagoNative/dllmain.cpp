#include <DynamicOutput/Output.hpp>
#include <Mod/CppUserModBase.hpp>
#include <Unreal/UFunction.hpp>
#include <Unreal/UObject.hpp>
#include <Unreal/UObjectGlobals.hpp>

#include <Windows.h>

#include <cstddef>
#include <cstdint>
#include <cstdio>
#include <filesystem>
#include <fstream>
#include <string>

#include "Catalog.generated.hpp"

extern "C" IMAGE_DOS_HEADER __ImageBase;

// Native half of the AP-only runtime. It has no quest hooks.
class EPNArchipelagoNative : public RC::CppUserModBase
{
private:
    RC::Unreal::UFunction* m_begin_overlap_function{};
    RC::Unreal::UFunction* m_set_as_picked_up_function{};
    RC::Unreal::CallbackId m_begin_overlap_pre_id{-1};
    RC::Unreal::CallbackId m_begin_overlap_post_id{-1};
    RC::Unreal::CallbackId m_set_as_picked_up_pre_id{-1};

    struct BeginOverlapParams
    {
        RC::Unreal::UObject* OverlappedComponent;
        RC::Unreal::UObject* OtherActor;
    };

    struct SetAsPickedUpParams
    {
        bool bPickedUp;
    };

    struct GuidValue
    {
        std::int32_t A;
        std::int32_t B;
        std::int32_t C;
        std::int32_t D;
    };

    inline static thread_local RC::Unreal::UObject* s_masked_pickup{};
    inline static thread_local RC::Unreal::UObject* s_original_other_actor{};
    inline static thread_local std::int32_t s_ap_collection_request_depth{};
    inline static bool s_reported_runtime_gate_locked{};

    static auto observer_file_path(const wchar_t* filename)
        -> std::filesystem::path
    {
        wchar_t module_path_buffer[32768]{};
        const auto module_path_length = GetModuleFileNameW(
            reinterpret_cast<HMODULE>(&__ImageBase),
            module_path_buffer,
            static_cast<DWORD>(std::size(module_path_buffer))
        );

        if (module_path_length == 0)
        {
            return {};
        }

        const auto mods_directory =
            std::filesystem::path{module_path_buffer}
                .parent_path()
                .parent_path()
                .parent_path();

        return mods_directory / L"EPNArchipelagoObserver" / filename;
    }

    static auto is_runtime_authorized() -> bool
    {
        std::ifstream gate_file{
            observer_file_path(L"ap_runtime_gate.txt")
        };
        std::string gate_line;
        return gate_file
            && std::getline(gate_file, gate_line)
            && gate_line.rfind("AUTHORIZED|", 0) == 0;
    }

    static auto get_authorized_session() -> std::string
    {
        std::ifstream gate_file{
            observer_file_path(L"ap_runtime_gate.txt")
        };
        std::string gate_line;
        if (
            !gate_file
            || !std::getline(gate_file, gate_line)
            || gate_line.rfind("AUTHORIZED|", 0) != 0
        )
        {
            return {};
        }

        const auto separator = gate_line.rfind('|');
        return separator == std::string::npos
            ? std::string{}
            : gate_line.substr(separator + 1);
    }

    static auto is_location_checked_for_authorized_session(
        const char* location_guid
    ) -> bool
    {
        const auto session = get_authorized_session();
        if (session.empty())
        {
            return false;
        }

        std::ifstream checked_file{
            observer_file_path(L"ap_checked_locations.log")
        };
        if (!checked_file)
        {
            return false;
        }

        const auto prefix = std::string{"CHECKED|"} + session + "|";
        const auto suffix = std::string{"|"} + location_guid;
        std::string line;
        while (std::getline(checked_file, line))
        {
            if (
                line.rfind(prefix, 0) == 0
                && line.size() >= suffix.size()
                && line.compare(
                    line.size() - suffix.size(),
                    suffix.size(),
                    suffix
                ) == 0
            )
            {
                return true;
            }
        }
        return false;
    }

    static auto is_catalog_location_checked(
        const EPN::Catalog::LocationRecord* location
    ) -> bool
    {
        if (!location)
        {
            return false;
        }

        char guid_text[37]{};
        std::snprintf(
            guid_text,
            sizeof(guid_text),
            "%08X-%08X-%08X-%08X",
            location->guid_a,
            location->guid_b,
            location->guid_c,
            location->guid_d
        );
        return is_location_checked_for_authorized_session(guid_text);
    }

    static auto find_catalog_location(RC::Unreal::UObject* pickup)
        -> const EPN::Catalog::LocationRecord*
    {
        if (!pickup)
        {
            return nullptr;
        }

        auto* guid =
            pickup->GetValuePtrByPropertyNameInChain<GuidValue>(
                STR("MyGuid")
            );
        if (!guid)
        {
            return nullptr;
        }

        return EPN::Catalog::find_location(
            static_cast<std::uint32_t>(guid->A),
            static_cast<std::uint32_t>(guid->B),
            static_cast<std::uint32_t>(guid->C),
            static_cast<std::uint32_t>(guid->D)
        );
    }

    static auto is_player_overlap_actor(RC::Unreal::UObject* actor) -> bool
    {
        if (!actor)
        {
            return false;
        }

        auto** player_state_storage =
            actor->GetValuePtrByPropertyNameInChain<RC::Unreal::UObject*>(
                STR("PlayerState")
            );
        return player_state_storage && *player_state_storage;
    }

    static auto on_set_as_picked_up_pre(
        RC::Unreal::UnrealScriptFunctionCallableContext& hook_context,
        void*
    ) -> void
    {
        if (
            !is_runtime_authorized()
            || s_ap_collection_request_depth > 0
        )
        {
            return;
        }

        auto& parameters =
            hook_context.GetParams<SetAsPickedUpParams>();
        if (!parameters.bPickedUp)
        {
            return;
        }

        const auto* location =
            find_catalog_location(hook_context.Context);
        if (
            !location
            || !location->restore_if_unchecked
            || is_catalog_location_checked(location)
        )
        {
            return;
        }

        // Inventory ownership must not consume an unchecked AP location.
        parameters.bPickedUp = false;
    }

    static auto on_begin_overlap_pre(
        RC::Unreal::UnrealScriptFunctionCallableContext& hook_context,
        void*
    ) -> void
    {
        auto* pickup = hook_context.Context;
        if (!pickup)
        {
            return;
        }

        auto* is_permanent =
            pickup->GetValuePtrByPropertyNameInChain<bool>(
                STR("bShouldDoPermaPickup")
            );
        if (!is_permanent || !*is_permanent)
        {
            return;
        }

        const auto* location = find_catalog_location(pickup);
        if (!location || !location->suppress_vanilla_reward)
        {
            return;
        }

        if (!is_runtime_authorized())
        {
            if (!s_reported_runtime_gate_locked)
            {
                RC::Output::send(
                    STR(
                        "[EPNNative] AP gate locked; vanilla pickup "
                        "behavior remains active\n"
                    )
                );
                s_reported_runtime_gate_locked = true;
            }
            return;
        }

        s_reported_runtime_gate_locked = false;
        auto& parameters = hook_context.GetParams<BeginOverlapParams>();
        if (!is_player_overlap_actor(parameters.OtherActor))
        {
            return;
        }

        auto* is_locked =
            pickup->GetValuePtrByPropertyNameInChain<bool>(STR("bIsLocked"));
        auto* has_been_unlocked =
            pickup->GetValuePtrByPropertyNameInChain<bool>(
                STR("bHasBeenUnlocked")
            );
        if (
            is_locked
            && *is_locked
            && (!has_been_unlocked || !*has_been_unlocked)
        )
        {
            return;
        }

        if (s_masked_pickup)
        {
            return;
        }

        s_masked_pickup = pickup;
        s_original_other_actor = parameters.OtherActor;
        parameters.OtherActor = pickup;
    }

    static auto on_begin_overlap_post(
        RC::Unreal::UnrealScriptFunctionCallableContext& hook_context,
        void*
    ) -> void
    {
        auto* pickup = hook_context.Context;
        if (!pickup || pickup != s_masked_pickup)
        {
            return;
        }

        auto& parameters = hook_context.GetParams<BeginOverlapParams>();
        parameters.OtherActor = s_original_other_actor;
        s_masked_pickup = nullptr;
        s_original_other_actor = nullptr;

        auto* set_as_picked_up =
            pickup->GetFunctionByNameInChain(STR("SetAsPickedUp"));
        if (!set_as_picked_up)
        {
            RC::Output::send(
                STR("[EPNNative] ERROR | SetAsPickedUp not found\n")
            );
            return;
        }

        SetAsPickedUpParams pickup_parameters{true};
        ++s_ap_collection_request_depth;
        pickup->ProcessEvent(set_as_picked_up, &pickup_parameters);
        --s_ap_collection_request_depth;
    }

public:
    EPNArchipelagoNative() : CppUserModBase()
    {
        ModName = STR("EPNArchipelagoNative");
        ModVersion = STR("1.0.0-ap-only");
        ModDescription = STR(
            "AP pickup reward suppression without quest modification"
        );
        ModAuthors = STR("Tim");
    }

    ~EPNArchipelagoNative() override
    {
        if (m_begin_overlap_function)
        {
            if (m_begin_overlap_pre_id >= 0)
            {
                m_begin_overlap_function->UnregisterHook(
                    m_begin_overlap_pre_id
                );
            }
            if (m_begin_overlap_post_id >= 0)
            {
                m_begin_overlap_function->UnregisterHook(
                    m_begin_overlap_post_id
                );
            }
        }

        if (
            m_set_as_picked_up_function
            && m_set_as_picked_up_pre_id >= 0
        )
        {
            m_set_as_picked_up_function->UnregisterHook(
                m_set_as_picked_up_pre_id
            );
        }
    }

    auto on_unreal_init() -> void override
    {
        m_begin_overlap_function =
            RC::Unreal::UObjectGlobals::StaticFindObject<
                RC::Unreal::UFunction*
            >(
                nullptr,
                nullptr,
                STR("/Script/Greylock.ProximityItem:BeginOverlap")
            );

        if (m_begin_overlap_function)
        {
            m_begin_overlap_pre_id =
                m_begin_overlap_function->RegisterPreHook(
                    &EPNArchipelagoNative::on_begin_overlap_pre
                );
            m_begin_overlap_post_id =
                m_begin_overlap_function->RegisterPostHook(
                    &EPNArchipelagoNative::on_begin_overlap_post
                );
        }

        m_set_as_picked_up_function =
            RC::Unreal::UObjectGlobals::StaticFindObject<
                RC::Unreal::UFunction*
            >(
                nullptr,
                nullptr,
                STR("/Script/Greylock.ProximityItem:SetAsPickedUp")
            );
        if (m_set_as_picked_up_function)
        {
            m_set_as_picked_up_pre_id =
                m_set_as_picked_up_function->RegisterPreHook(
                    &EPNArchipelagoNative::on_set_as_picked_up_pre
                );
        }

        RC::Output::send(
            STR(
                "[EPNNative] AP-only runtime ready | overlap_pre={} | "
                "overlap_post={} | location_guard={}\n"
            ),
            m_begin_overlap_pre_id,
            m_begin_overlap_post_id,
            m_set_as_picked_up_pre_id
        );
    }
};

#define EPN_NATIVE_API __declspec(dllexport)

extern "C"
{
    EPN_NATIVE_API RC::CppUserModBase* start_mod()
    {
        return new EPNArchipelagoNative();
    }

    EPN_NATIVE_API void uninstall_mod(RC::CppUserModBase* mod)
    {
        delete mod;
    }
}
