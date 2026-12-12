package com.testmobile.backend.service;

import com.testmobile.backend.entity.SplashScreen;
import com.testmobile.backend.repository.SplashScreenRepository;
import org.springframework.stereotype.Service;
import org.springframework.web.multipart.MultipartFile;

import java.io.IOException;
import java.io.InputStream;
import java.nio.file.Files;
import java.nio.file.Path;
import java.nio.file.Paths;
import java.nio.file.StandardCopyOption;
import java.time.LocalDateTime;
import java.util.List;
import java.util.UUID;

@Service
public class SplashService {

    private final SplashScreenRepository repository;

    private final Path uploadDirectory =
            Paths.get("uploads", "splash")
                    .toAbsolutePath()
                    .normalize();

    public SplashService(
            SplashScreenRepository repository
    ) {
        this.repository = repository;

        try {
            Files.createDirectories(uploadDirectory);

            System.out.println(
                    "Splash upload directory: "
                            + uploadDirectory
            );

        } catch (IOException e) {
            throw new RuntimeException(
                    "Could not create splash upload directory",
                    e
            );
        }
    }

    // =========================================================
    // GET CURRENT SPLASH
    // =========================================================

    public SplashScreen getCurrentSplash() {

        LocalDateTime now = LocalDateTime.now();

        return repository
                .findFirstByActiveTrueAndStartAtLessThanEqualAndEndAtGreaterThanEqualOrderByStartAtDesc(
                        now,
                        now
                )
                .orElse(null);
    }

    // =========================================================
    // GET ALL SPLASH SCREENS
    // =========================================================

    public List<SplashScreen> getAll() {

        return repository.findAllByOrderByStartAtDesc();
    }

    // =========================================================
    // CREATE SPLASH
    // =========================================================

    public SplashScreen create(
            MultipartFile file,
            LocalDateTime startAt,
            LocalDateTime endAt
    ) {

        if (file == null || file.isEmpty()) {
            throw new RuntimeException(
                    "Splash image is required"
            );
        }

        if (startAt == null || endAt == null) {
            throw new RuntimeException(
                    "Start date and end date are required"
            );
        }

        if (!endAt.isAfter(startAt)) {
            throw new RuntimeException(
                    "End date must be after start date"
            );
        }

        String contentType =
                file.getContentType();

        if (contentType == null ||
                !contentType.startsWith("image/")) {

            throw new RuntimeException(
                    "Only image files are allowed"
            );
        }

        String originalName =
                file.getOriginalFilename();

        String extension = "";

        if (originalName != null &&
                originalName.contains(".")) {

            extension =
                    originalName.substring(
                            originalName.lastIndexOf(".")
                    ).toLowerCase();
        }

        String filename =
                UUID.randomUUID() + extension;

        Path target =
                uploadDirectory
                        .resolve(filename)
                        .normalize();

        if (!target.startsWith(uploadDirectory)) {
            throw new RuntimeException(
                    "Invalid file path"
            );
        }

        try {

            Files.createDirectories(
                    uploadDirectory
            );

            try (InputStream inputStream =
                         file.getInputStream()) {

                Files.copy(
                        inputStream,
                        target,
                        StandardCopyOption.REPLACE_EXISTING
                );
            }

        } catch (IOException e) {

            throw new RuntimeException(
                    "Failed to save splash image",
                    e
            );
        }

        SplashScreen splash =
                new SplashScreen();

        splash.setImageUrl(
                "/uploads/splash/" + filename
        );

        splash.setStartAt(startAt);
        splash.setEndAt(endAt);
        splash.setActive(true);

        return repository.save(splash);
    }

    // =========================================================
    // DELETE SPLASH
    // =========================================================

    public void delete(Long id) {

        SplashScreen splash =
                repository.findById(id)
                        .orElseThrow(() ->
                                new RuntimeException(
                                        "Splash not found: " + id
                                )
                        );

        deleteImage(
                splash.getImageUrl()
        );

        repository.delete(splash);
    }

    // =========================================================
    // DELETE IMAGE
    // =========================================================

    private void deleteImage(
            String imageUrl
    ) {

        if (imageUrl == null ||
                imageUrl.isBlank()) {
            return;
        }

        if (!imageUrl.startsWith(
                "/uploads/splash/"
        )) {
            return;
        }

        String filename =
                imageUrl.substring(
                        "/uploads/splash/".length()
                );

        if (filename.contains("..") ||
                filename.contains("/") ||
                filename.contains("\\")) {
            return;
        }

        Path file =
                uploadDirectory
                        .resolve(filename)
                        .normalize();

        if (!file.startsWith(uploadDirectory)) {
            return;
        }

        try {

            Files.deleteIfExists(file);

        } catch (IOException e) {

            System.err.println(
                    "Could not delete splash image: "
                            + e.getMessage()
            );
        }
    }
}
