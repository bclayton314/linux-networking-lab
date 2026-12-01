[
    {
        "Name": "linux-networking-lab_lab_net",
        "Id": "f6bf2a3cee41b93926c37a10a968efd9409516fc19362a82e3b864e5c11677e6",
        "Created": "2026-11-30T23:48:53.376964403Z",
        "Scope": "local",
        "Driver": "bridge",
        "EnableIPv4": true,
        "EnableIPv6": false,
        "IPAM": {
            "Driver": "default",
            "Options": null,
            "Config": [
                {
                    "Subnet": "172.18.0.0/16",
                    "Gateway": "172.18.0.1"
                }
            ]
        },
        "Internal": false,
        "Attachable": false,
        "Ingress": false,
        "ConfigFrom": {
            "Network": ""
        },
        "ConfigOnly": false,
        "Options": {
            "com.docker.network.enable_ipv4": "true",
            "com.docker.network.enable_ipv6": "false"
        },
        "Labels": {
            "com.docker.compose.config-hash": "d1bb5df7d883a84798b0a669542f1b0b29b3aa8d5891b2230147ad8e59093f70",
            "com.docker.compose.network": "lab_net",
            "com.docker.compose.project": "linux-networking-lab",
            "com.docker.compose.version": "5.7.1"
        },
        "Containers": {
            "087628d078a9f749fb6587a8789f7fbdb5d61c1cb3c8536a11d68cdf7505d706": {
                "Name": "lab-client",
                "EndpointID": "37b4fc05a4f8879425802b53a071f3a21ed3cfd2caa92d428c4b938ea09d6394",
                "MacAddress": "ba:5f:6e:28:2e:62",
                "IPv4Address": "172.18.0.2/16",
                "IPv6Address": ""
            },
            "f0b10a76faff1a0b41c22344b860f069b5e5589bf32ea98ec0d4879ad3531559": {
                "Name": "lab-server",
                "EndpointID": "89c71212eaf6e576782e42c9eab2e3394f9b0dfb59cc92ed804aa489c3f2eb6e",
                "MacAddress": "4a:9e:56:d0:fc:81",
                "IPv4Address": "172.18.0.3/16",
                "IPv6Address": ""
            }
        },
        "Status": {
            "IPAM": {
                "Subnets": {
                    "172.18.0.0/16": {
                        "IPsInUse": 5,
                        "DynamicIPsAvailable": 65531
                    }
                }
            }
        }
    }
]