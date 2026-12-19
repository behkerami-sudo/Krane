add_executable(krane_core_logic_test
    core_logic_test.cpp
)

target_include_directories(krane_core_logic_test PRIVATE
    ${CMAKE_SOURCE_DIR}/src
)

target_compile_options(krane_core_logic_test PRIVATE
    -Wall
    -Wextra
    -Wpedantic
)

add_test(NAME core_logic_test COMMAND krane_core_logic_test)
