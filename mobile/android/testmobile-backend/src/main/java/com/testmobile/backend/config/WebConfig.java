package com.testmobile.backend;

import org.springframework.context.annotation.Configuration;
import org.springframework.web.servlet.config.annotation.ResourceHandlerRegistry;
import org.springframework.web.servlet.config.annotation.WebMvcConfigurer;

@Configuration
public class WebConfig implements WebMvcConfigurer {

    @Override
    public void addResourceHandlers(
            ResourceHandlerRegistry registry
    ) {

        registry.addResourceHandler(
                "/uploads/food/**"
        ).addResourceLocations(
                "file:uploads/food/"
        );

        registry.addResourceHandler(
                "/uploads/splash/**"
        ).addResourceLocations(
                "file:uploads/splash/"
        );
    }
}
