package com.testmobile.backend.repository;

import com.testmobile.backend.entity.SplashScreen;
import org.springframework.data.jpa.repository.JpaRepository;

import java.time.LocalDateTime;
import java.util.List;
import java.util.Optional;

public interface SplashScreenRepository
        extends JpaRepository<SplashScreen, Long> {

    Optional<SplashScreen>
    findFirstByActiveTrueAndStartAtLessThanEqualAndEndAtGreaterThanEqualOrderByStartAtDesc(
            LocalDateTime startAt,
            LocalDateTime endAt
    );

    List<SplashScreen>
    findAllByOrderByStartAtDesc();
}
