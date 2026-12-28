
#pragma once

#include <string>

#include <thread>

#include <mutex>

#include <atomic>

#include <iostream>

#include <sstream>

#include <cstring>

#include <unistd.h>

#include <arpa/inet.h>

#include <netdb.h>



struct Job {

    std::string job_id;

    uint64_t header_seed = 0;

    uint64_t target = 0x00000000000000FFULL;

    bool valid = false;

};



class StratumClient {

public:

    StratumClient(const std::string& url, const std::string& user, const std::string& pass)

        : url_(url), user_(user), pass_(pass) {}

    ~StratumClient() { stop(); }



    void start() {

        running_ = true;

        parse_url();

        worker_ = std::thread(&StratumClient::loop, this);

    }



    void stop() {

        running_ = false;

        if (sock_ >= 0) { close(sock_); sock_ = -1; }

        if (worker_.joinable()) worker_.join();

    }



    Job get_job() {

        std::lock_guard<std::mutex> lock(job_mtx_);

        return current_job_;

    }



    void submit_share(const std::string& job_id, uint64_t nonce) {

        std::lock_guard<std::mutex> lock(send_mtx_);

        if (sock_ < 0) return;

        std::ostringstream oss;

        oss << "{\"id\":" << ++msg_id_ << ",\"method\":\"mining.submit\",\"params\":[\""

            << user_ << "\",\"" << job_id << "\",\"" << std::hex << nonce << "\"]}\n";

        std::string payload = oss.str();

        send(sock_, payload.c_str(), payload.size(), 0);

        std::cout << "[STRATUM] Share submitted: job=" << job_id << " nonce=" << std::hex << nonce << std::dec << std::endl;

    }



private:

    std::string url_, user_, pass_, host_, port_;

    int sock_ = -1;

    std::atomic<bool> running_{false};

    std::atomic<int> msg_id_{1};

    std::thread worker_;

    std::mutex job_mtx_, send_mtx_;

    Job current_job_;



    void parse_url() {

        std::string u = url_;

        auto pos = u.find("://");

        if (pos != std::string::npos) u = u.substr(pos + 3);

        auto colon = u.find(':');

        if (colon != std::string::npos) { host_ = u.substr(0, colon); port_ = u.substr(colon + 1); }

        else { host_ = u; port_ = "3333"; }

    }



    bool connect_pool() {

        struct addrinfo hints{}, *res = nullptr;

        hints.ai_family = AF_INET;

        hints.ai_socktype = SOCK_STREAM;

        if (getaddrinfo(host_.c_str(), port_.c_str(), &hints, &res) != 0) return false;

        sock_ = socket(res->ai_family, res->ai_socktype, res->ai_protocol);

        if (sock_ < 0 || connect(sock_, res->ai_addr, res->ai_addrlen) < 0) {

            if (sock_ >= 0) close(sock_);

            sock_ = -1;

            freeaddrinfo(res);

            return false;

        }

        freeaddrinfo(res);

        std::cout << "[STRATUM] Connected to " << host_ << ":" << port_ << std::endl;

        return true;

    }



    void send_raw(const std::string& msg) {

        std::lock_guard<std::mutex> lock(send_mtx_);

        if (sock_ >= 0) send(sock_, msg.c_str(), msg.size(), 0);

    }



    void loop() {

        while (running_) {

            if (!connect_pool()) {

                std::this_thread::sleep_for(std::chrono::seconds(5));

                continue;

            }

            send_raw("{\"id\":1,\"method\":\"mining.subscribe\",\"params\":[\"satoshi-miner/0.2.0\"]}\n");

            send_raw("{\"id\":2,\"method\":\"mining.authorize\",\"params\":[\"" + user_ + "\",\"" + pass_ + "\"]}\n");

            char buf[4096];

            std::string pending;

            while (running_) {

                ssize_t n = recv(sock_, buf, sizeof(buf) - 1, 0);

                if (n <= 0) break;

                buf[n] = '\0';

                pending += buf;

                size_t nl;

                while ((nl = pending.find('\n')) != std::string::npos) {

                    std::string line = pending.substr(0, nl);

                    pending.erase(0, nl + 1);

                    if (line.find("mining.notify") != std::string::npos) {

                        std::lock_guard<std::mutex> lock(job_mtx_);

                        current_job_.job_id = std::to_string(++msg_id_);

                        current_job_.header_seed = std::hash<std::string>{}(line);

                        current_job_.valid = true;

                        std::cout << "[STRATUM] New job: " << current_job_.job_id << std::endl;

                    }

                }

            }

            close(sock_); sock_ = -1;

            if (running_) std::this_thread::sleep_for(std::chrono::seconds(5));

        }

    }

};

