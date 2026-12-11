/*
 * Copyright (c) 2024, WSO2 LLC. (http://www.wso2.com)
 *
 * WSO2 LLC. licenses this file to you under the Apache License,
 * Version 2.0 (the "License"); you may not use this file except
 * in compliance with the License.
 * You may obtain a copy of the License at
 *
 *    http://www.apache.org/licenses/LICENSE-2.0
 *
 * Unless required by applicable law or agreed to in writing,
 * software distributed under the License is distributed on an
 * "AS IS" BASIS, WITHOUT WARRANTIES OR CONDITIONS OF ANY
 * KIND, either express or implied. See the License for the
 * specific language governing permissions and limitations
 * under the License.
 */

package io.ballerina.lib.aws.mpm;

import io.ballerina.lib.aws.ClientSettings;
import io.ballerina.lib.aws.auth.ProviderFactory;
import io.ballerina.runtime.api.utils.StringUtils;
import io.ballerina.runtime.api.values.BMap;
import io.ballerina.runtime.api.values.BString;
import software.amazon.awssdk.auth.credentials.AwsCredentialsProvider;
import software.amazon.awssdk.regions.Region;

/**
 * {@code ConnectionConfig} contains the java representation of the Ballerina AWS MPM client configurations.
 *
 * @param region              the AWS region the client communicates with
 * @param credentialsProvider the resolved AWS credentials provider
 * @param endpointConfig      the optional endpoint configuration ({@code null} when unset)
 * @param settings            the shared {@code aws:ClientConfig} settings (proxy, secureSocket, timeout,
 *                            retryConfig, poolConfig)
 */
public record ConnectionConfig(Region region, AwsCredentialsProvider credentialsProvider,
        BMap<BString, Object> endpointConfig, ClientSettings settings) {
    private static final BString CONNECTION_CONFIG_REGION = StringUtils.fromString("region");
    private static final BString CONNECTION_CONFIG_AUTH_CONFIG = StringUtils.fromString("auth");
    private static final BString CONNECTION_CONFIG_ENDPOINT = StringUtils.fromString("endpoint");

    public ConnectionConfig(BMap<BString, Object> bConnectionConfig) {
        this(bConnectionConfig, ClientSettings.from(bConnectionConfig));
    }

    // The settings are validated first, and the credential provider's STS/SSO calls use them too.
    private ConnectionConfig(BMap<BString, Object> bConnectionConfig, ClientSettings settings) {
        this(getRegion(bConnectionConfig),
                ProviderFactory.buildProvider(bConnectionConfig.get(CONNECTION_CONFIG_AUTH_CONFIG), settings),
                getEndpointConfig(bConnectionConfig), settings);
    }

    private static Region getRegion(BMap<BString, Object> bConnectionConfig) {
        return Region.of(bConnectionConfig.getStringValue(CONNECTION_CONFIG_REGION).getValue());
    }

    @SuppressWarnings("unchecked")
    private static BMap<BString, Object> getEndpointConfig(BMap<BString, Object> bConnectionConfig) {
        // The `endpoint` field is optional; null when not configured.
        return (BMap<BString, Object>) bConnectionConfig.getMapValue(CONNECTION_CONFIG_ENDPOINT);
    }
}
