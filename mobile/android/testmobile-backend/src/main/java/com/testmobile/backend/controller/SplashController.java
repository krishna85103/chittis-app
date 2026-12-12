package com.testmobile.backend.controller;

import com.testmobile.backend.entity.SplashScreen;
import com.testmobile.backend.service.SplashService;
import org.springframework.http.HttpStatus;
import org.springframework.web.bind.annotation.*;
import org.springframework.web.multipart.MultipartFile;

import java.time.LocalDateTime;
import java.util.List;
import java.util.Map;

@RestController
@RequestMapping("/api/splash")
@CrossOrigin(origins = "*")
public class SplashController {

    private final SplashService service;

    public SplashController(SplashService service) {
        this.service = service;
    }

    // =========================================================
    // MOBILE APP
    // GET /api/splash
    // =========================================================

    @GetMapping
    public Map<String, String> getCurrentSplash() {

        SplashScreen splash =
                service.getCurrentSplash();

        if (splash == null) {
            return Map.of(
                    "imageUrl",
                    ""
            );
        }

        return Map.of(
                "imageUrl",
                splash.getImageUrl()
        );
    }

    // =========================================================
    // ADMIN - GET ALL
    // GET /api/splash/all
    // =========================================================

    @GetMapping("/all")
    public List<SplashScreen> getAll() {

        return service.getAll();
    }

    // =========================================================
    // ADMIN - UPLOAD SPLASH
    // POST /api/splash
    // =========================================================

    @PostMapping(
            consumes = "multipart/form-data"
    )
    @ResponseStatus(HttpStatus.CREATED)
    public SplashScreen create(
            @RequestParam("image") MultipartFile image,
            @RequestParam("startAt") String startAt,
            @RequestParam("endAt") String endAt
    ) {

        return service.create(
                image,
                LocalDateTime.parse(startAt),
                LocalDateTime.parse(endAt)
        );
    }

    // =========================================================
    // ADMIN - DELETE SPLASH
    // DELETE /api/splash/{id}
    // =========================================================

    @DeleteMapping("/{id}")
    @ResponseStatus(HttpStatus.NO_CONTENT)
    public void delete(
            @PathVariable Long id
    ) {

        service.delete(id);
    }
}
