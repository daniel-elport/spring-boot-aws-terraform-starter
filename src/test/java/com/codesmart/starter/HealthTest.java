package com.codesmart.starter;

import static org.assertj.core.api.Assertions.assertThat;

import org.junit.jupiter.params.ParameterizedTest;
import org.junit.jupiter.params.provider.ValueSource;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.http.HttpStatus;
import org.springframework.test.web.servlet.assertj.MockMvcTester;

@PostgresTest
class HealthTest {

    @Autowired
    MockMvcTester mvc;

    @ParameterizedTest
    @ValueSource(strings = {"/actuator/health/liveness", "/actuator/health/readiness"})
    void probesUsedByEcsAndTheLoadBalancerAreUp(String probe) {
        assertThat(mvc.get().uri(probe)).hasStatusOk().bodyJson().extractingPath("$.status").isEqualTo("UP");
    }

    @ParameterizedTest
    @ValueSource(strings = {"/actuator/env", "/actuator/beans", "/actuator/heapdump"})
    void nothingElseOfTheActuatorIsExposed(String endpoint) {
        assertThat(mvc.get().uri(endpoint)).hasStatus(HttpStatus.NOT_FOUND);
    }
}
