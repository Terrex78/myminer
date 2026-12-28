
cmake_minimum_required(VERSION 3.20)

project(satoshi-miner LANGUAGES CXX CUDA)

set(CMAKE_CXX_STANDARD 17)

set(CMAKE_CUDA_STANDARD 17)

# Для CUDA 11.5 используем sm_86; после обновления CUDA до 12.8+ можно поставить 120

set(CMAKE_CUDA_ARCHITECTURES "120")

find_package(Threads REQUIRED)

add_executable(satoshi-miner src/main.cu)

target_link_libraries(satoshi-miner PRIVATE Threads::Threads)

target_compile_options(satoshi-miner PRIVATE $<$<COMPILE_LANGUAGE:CUDA>:-O3 --use_fast_math>)

