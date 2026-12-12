
package com.testmobile.backend;

import jakarta.servlet.FilterChain;
import jakarta.servlet.ServletException;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;

import org.springframework.http.MediaType;
import org.springframework.stereotype.Component;
import org.springframework.web.filter.OncePerRequestFilter;
import org.springframework.web.util.ContentCachingRequestWrapper;
import org.springframework.web.util.ContentCachingResponseWrapper;

import java.io.IOException;
import java.nio.charset.Charset;
import java.nio.charset.StandardCharsets;

@Component
public class HttpLoggingFilter extends OncePerRequestFilter {

    private static final int MAX_BODY_LENGTH = 5000;

    @Override
    protected void doFilterInternal(
            HttpServletRequest request,
            HttpServletResponse response,
            FilterChain filterChain)
            throws ServletException, IOException {

        ContentCachingRequestWrapper wrappedRequest =
                new ContentCachingRequestWrapper(request);

        ContentCachingResponseWrapper wrappedResponse =
                new ContentCachingResponseWrapper(response);

        long startTime = System.currentTimeMillis();

        try {
            filterChain.doFilter(wrappedRequest, wrappedResponse);
        } finally {

            long duration =
                    System.currentTimeMillis() - startTime;

            System.out.println();
            System.out.println("========== HTTP REQUEST ==========");

            System.out.println("Method : " + request.getMethod());
            System.out.println("URI    : " + request.getRequestURI());

            if (request.getQueryString() != null) {
                System.out.println("Query  : " + request.getQueryString());
            }

            System.out.println("Body   : " +
                    getReadableBody(
                            wrappedRequest.getContentAsByteArray(),
                            request.getContentType()
                    ));

            System.out.println("==================================");

            System.out.println();
            System.out.println("========= HTTP RESPONSE ==========");

            System.out.println("Status : " + wrappedResponse.getStatus());
            System.out.println("Time   : " + duration + " ms");

            System.out.println("Body   : " +
                    getReadableBody(
                            wrappedResponse.getContentAsByteArray(),
                            wrappedResponse.getContentType()
                    ));

            System.out.println("==================================");
            System.out.println();

            // Important: Send cached response body to the client.
            wrappedResponse.copyBodyToResponse();
        }
    }

    private String getReadableBody(byte[] body, String contentType) {

        if (body == null || body.length == 0) {
            return "(empty)";
        }

        if (contentType == null) {
            return "(skipped: unknown content type)";
        }

        try {
            MediaType mediaType = MediaType.parseMediaType(contentType);

            // Only log textual content.
            boolean isText =
                    mediaType.isCompatibleWith(MediaType.APPLICATION_JSON) ||
                    mediaType.isCompatibleWith(MediaType.APPLICATION_XML) ||
                    mediaType.isCompatibleWith(MediaType.TEXT_PLAIN) ||
                    mediaType.isCompatibleWith(MediaType.TEXT_HTML) ||
                    mediaType.isCompatibleWith(MediaType.TEXT_XML) ||
                    mediaType.getSubtype().endsWith("+json") ||
                    mediaType.getSubtype().endsWith("+xml") ||
                    mediaType.getType().equals("text");

            if (!isText) {
                return "(binary content skipped: " + contentType + ")";
            }

            Charset charset = mediaType.getCharset();

            if (charset == null) {
                charset = StandardCharsets.UTF_8;
            }

            String result = new String(body, charset);

            // Mask sensitive information.
            result = maskSensitiveData(result);

            // Prevent huge log entries.
            if (result.length() > MAX_BODY_LENGTH) {
                result = result.substring(0, MAX_BODY_LENGTH)
                        + "... (truncated)";
            }

            return result;

        } catch (Exception e) {
            return "(unable to read body)";
        }
    }

    private String maskSensitiveData(String body) {

        if (body == null || body.isBlank()) {
            return "(empty)";
        }

        // Mask password
        body = body.replaceAll(
                "(?i)(\"password\"\\s*:\\s*\")[^\"]*(\")",
                "$1***$2"
        );

        // Mask access tokens
        body = body.replaceAll(
                "(?i)(\"access_token\"\\s*:\\s*\")[^\"]*(\")",
                "$1***$2"
        );

        // Mask refresh tokens
        body = body.replaceAll(
                "(?i)(\"refresh_token\"\\s*:\\s*\")[^\"]*(\")",
                "$1***$2"
        );

        return body;
    }
}
