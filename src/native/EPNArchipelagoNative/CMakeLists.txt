cmake_minimum_required(VERSION 3.18)

set(TARGET EPNArchipelagoNative)
project(${TARGET})

add_library(${TARGET} SHARED
    dllmain.cpp
    Catalog.generated.hpp
)

target_include_directories(${TARGET} PRIVATE .)
target_link_libraries(${TARGET} PUBLIC UE4SS)
