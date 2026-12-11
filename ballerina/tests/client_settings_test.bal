// Copyright (c) 2026 WSO2 LLC. (http://www.wso2.com).
//
// WSO2 LLC. licenses this file to you under the Apache License,
// Version 2.0 (the "License"); you may not use this file except
// in compliance with the License.
// You may obtain a copy of the License at
//
// http://www.apache.org/licenses/LICENSE-2.0
//
// Unless required by applicable law or agreed to in writing,
// software distributed under the License is distributed on an
// "AS IS" BASIS, WITHOUT WARRANTIES OR CONDITIONS OF ANY
// KIND, either express or implied.  See the License for the
// specific language governing permissions and limitations
// under the License.

// Client settings tests against a local self-signed HTTPS stub Marketplace Metering service; the proxy tunnel and the
// timeout are covered in native/src/test.

import ballerina/http;
import ballerina/test;
import ballerinax/aws;

const int STUB_PORT = 28446;
const string STUB_URL = "https://localhost:28446";
const string STUB_CERT = "tests/resources/server.pem";
const string STUB_CUSTOMER_IDENTIFIER = "stub-customer";

listener http:Listener stubListener = new (STUB_PORT, secureSocket = {
    key: {path: "tests/resources/server.p12", password: "changeit"}
});

service / on stubListener {
    resource function post .() returns http:Response {
        http:Response response = new;
        response.setPayload({
            "CustomerIdentifier": STUB_CUSTOMER_IDENTIFIER,
            "CustomerAWSAccountId": "000000000000",
            "ProductCode": "stub-product"
        }, "application/x-amz-json-1.1");
        return response;
    }
}

function newStubClient(aws:ClientSecureSocket? secureSocket = ()) returns Client|error {
    return new ({
        region: aws:US_EAST_1,
        auth: {accessKeyId: "AKIATEST", secretAccessKey: "secret"},
        endpoint: {customEndpoint: STUB_URL},
        secureSocket
    });
}

@test:Config {groups: ["client-settings"]}
function testSelfSignedEndpointRejectedWithoutCert() returns error? {
    Client mpm = check newStubClient();
    ResolveCustomerResponse|Error result = mpm->resolveCustomer("token");
    test:assertTrue(result is Error, "a self-signed certificate must not be trusted by default");
    check mpm.close();
}

@test:Config {groups: ["client-settings"]}
function testSelfSignedEndpointAcceptedWithCert() returns error? {
    Client mpm = check newStubClient({cert: STUB_CERT});
    ResolveCustomerResponse response = check mpm->resolveCustomer("token");
    test:assertEquals(response.customerIdentifier, STUB_CUSTOMER_IDENTIFIER);
    check mpm.close();
}

@test:Config {groups: ["client-settings"]}
function testSelfSignedEndpointAcceptedWithTrustStore() returns error? {
    Client mpm = check newStubClient({cert: {path: "tests/resources/server.p12", password: "changeit"}});
    ResolveCustomerResponse response = check mpm->resolveCustomer("token");
    test:assertEquals(response.customerIdentifier, STUB_CUSTOMER_IDENTIFIER);
    check mpm.close();
}

@test:Config {groups: ["client-settings"]}
function testAllSettingsAcceptedAtInit() returns error? {
    Client mpm = check new ({
        region: aws:US_EAST_1,
        auth: {accessKeyId: "AKIATEST", secretAccessKey: "secret"},
        proxy: {host: "proxy.internal", port: 3128, userName: "user", password: "pass"},
        secureSocket: {cert: STUB_CERT},
        timeout: 30,
        retryConfig: {count: 3, interval: 0.5, maxWaitInterval: 10, statusCodes: [503]},
        poolConfig: {maxActiveConnections: 20, waitTime: 5, minEvictableIdleTime: 60}
    });
    check mpm.close();
}

@test:Config {groups: ["client-settings"]}
function testInvalidProxyPortFailsAtInit() {
    Client|Error result = new ({
        region: aws:US_EAST_1,
        auth: {accessKeyId: "AKIATEST", secretAccessKey: "secret"},
        proxy: {host: "proxy.internal", port: 70000}
    });
    test:assertTrue(result is Error, "an invalid proxy port must fail at init");
}

@test:Config {groups: ["client-settings"]}
function testMissingCertFileFailsAtInit() {
    Client|Error result = new ({
        region: aws:US_EAST_1,
        auth: {accessKeyId: "AKIATEST", secretAccessKey: "secret"},
        secureSocket: {cert: "tests/resources/no-such-cert.pem"}
    });
    test:assertTrue(result is Error, "an unreadable certificate must fail at init");
}

@test:Config {groups: ["client-settings"]}
function testNonPositiveTimeoutFailsAtInit() {
    Client|Error result = new ({
        region: aws:US_EAST_1,
        auth: {accessKeyId: "AKIATEST", secretAccessKey: "secret"},
        timeout: -1
    });
    test:assertTrue(result is Error, "a negative timeout must fail at init");
}

@test:Config {groups: ["client-settings"]}
function testNegativeRetryCountFailsAtInit() {
    Client|Error result = new ({
        region: aws:US_EAST_1,
        auth: {accessKeyId: "AKIATEST", secretAccessKey: "secret"},
        retryConfig: {count: -1}
    });
    test:assertTrue(result is Error, "a negative retry count must fail at init");
}
