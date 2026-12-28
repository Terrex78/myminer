
cmake_minimum_required(VERSION 3.20)

project(myminer LANGUAGES CXX CUDA)

set(CMAKE_CXX_STANDARD 17)

set(CMAKE_CUDA_STANDARD 17)

# Для CUDA 11.5 используем sm_86; после обновления CUDA до 12.8+ можно поставить 120

set(CMAKE_CUDA_ARCHITECTURES "86")

find_package(Threads REQUIRED)

add_executable(myminer src/main.cu)

target_link_libraries(myminer PRIVATE Threads::Threads)

target_compile_options(myminer PRIVATE $<$<COMPILE_LANGUAGE:CUDA>:-O3 --use_fast_math>)

