package com.watertracker;

import org.springframework.boot.SpringApplication;
import org.springframework.boot.autoconfigure.SpringBootApplication;
import org.springframework.boot.context.properties.ConfigurationPropertiesScan;

@SpringBootApplication
@ConfigurationPropertiesScan
public class WaterTrackerApplication {

    public static void main(String[] args) {
        SpringApplication.run(WaterTrackerApplication.class, args);
    }
}
