package com.watertracker;

import org.springframework.boot.SpringApplication;

public class TestWaterTrackerApplication {

	public static void main(String[] args) {
		SpringApplication.from(WaterTrackerApplication::main).with(TestcontainersConfiguration.class).run(args);
	}

}
