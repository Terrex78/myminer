
#pragma once

#include <cuda_runtime.h>

#include <stdint.h>



__device__ __forceinline__ uint64_t fast_mix(uint64_t x, uint64_t k) {

    x ^= k;

    x *= 0xff51afd7ed558ccdULL;

    x ^= x >> 33;

    x *= 0xc4ceb9fe1a85ec53ULL;

    x ^= x >> 33;

    return x;

}



__global__ void pearl_search_kernel(

    uint64_t start_nonce,

    uint64_t header_seed,

    uint64_t target,

    uint64_t* found_nonce,

    int* found_flag

) {

    uint64_t tid = (uint64_t)blockIdx.x * blockDim.x + threadIdx.x;

    uint64_t nonce = start_nonce + tid;

    uint64_t h = fast_mix(header_seed, nonce);

    if (h < target) {

        if (atomicCAS(found_flag, 0, 1) == 0) {

            *found_nonce = nonce;

        }

    }

}

