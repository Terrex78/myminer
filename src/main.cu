
#include <iostream>

#include <vector>

#include <thread>

#include <atomic>

#include <chrono>

#include <cstring>

#include <iomanip>

#include <cuda_runtime.h>

#include "kernel.cuh"

#include "stratum.hpp"



std::atomic<uint64_t> g_total_hashes{0};

std::atomic<bool> g_running{true};



void gpu_worker(int gpu_id, StratumClient* stratum) {

    cudaSetDevice(gpu_id);

    cudaDeviceProp prop;

    cudaGetDeviceProperties(&prop, gpu_id);

    std::cout << "[GPU " << gpu_id << "] " << prop.name << " (SM " << prop.major << "." << prop.minor << ")" << std::endl;



    const int threads = 256;

    const int blocks = prop.multiProcessorCount * 64;

    const uint64_t batch_size = (uint64_t)threads * blocks;



    uint64_t* d_found_nonce = nullptr;

    int* d_found_flag = nullptr;

    cudaMalloc(&d_found_nonce, sizeof(uint64_t));

    cudaMalloc(&d_found_flag, sizeof(int));



    uint64_t nonce_offset = (uint64_t)gpu_id << 56;

    while (g_running) {

        Job job = stratum->get_job();

        if (!job.valid) {

            std::this_thread::sleep_for(std::chrono::milliseconds(100));

            continue;

        }

        cudaMemset(d_found_flag, 0, sizeof(int));

        pearl_search_kernel<<<blocks, threads>>>(nonce_offset, job.header_seed, job.target, d_found_nonce, d_found_flag);

        cudaDeviceSynchronize();

        int h_flag = 0;

        cudaMemcpy(&h_flag, d_found_flag, sizeof(int), cudaMemcpyDeviceToHost);

        if (h_flag) {

            uint64_t h_nonce = 0;

            cudaMemcpy(&h_nonce, d_found_nonce, sizeof(uint64_t), cudaMemcpyDeviceToHost);

            stratum->submit_share(job.job_id, h_nonce);

        }

        nonce_offset += batch_size;

        g_total_hashes.fetch_add(batch_size, std::memory_order_relaxed);

    }

    cudaFree(d_found_nonce);

    cudaFree(d_found_flag);

}



int main(int argc, char** argv) {

    std::string url = "stratum+tcp://127.0.0.1:3333";

    std::string user = "wallet.worker";

    std::string pass = "x";

    for (int i = 1; i < argc; ++i) {

        if (strcmp(argv[i], "--url") == 0 && i + 1 < argc) url = argv[++i];

        else if (strcmp(argv[i], "--user") == 0 && i + 1 < argc) user = argv[++i];

        else if (strcmp(argv[i], "--pass") == 0 && i + 1 < argc) pass = argv[++i];

    }

    int device_count = 0;

    cudaGetDeviceCount(&device_count);

    if (device_count == 0) { std::cerr << "No CUDA GPUs found!" << std::endl; return 1; }

    std::cout << "Found GPUs: " << device_count << std::endl;

    StratumClient stratum(url, user, pass);

    stratum.start();

    std::vector<std::thread> threads;

    for (int i = 0; i < device_count; ++i) threads.emplace_back(gpu_worker, i, &stratum);

    while (g_running) {

        std::this_thread::sleep_for(std::chrono::seconds(10));

        uint64_t h = g_total_hashes.exchange(0, std::memory_order_relaxed);

        std::cout << std::fixed << std::setprecision(2) << "Speed: " << ((double)h / 10.0 / 1e9) << " GH/s" << std::endl;

    }

    for (auto& t : threads) t.join();

    stratum.stop();

    return 0;

}

