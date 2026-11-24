package com.suivichantiers.security;

import com.fasterxml.jackson.databind.ObjectMapper;
import com.suivichantiers.exception.ApiError;
import com.suivichantiers.repository.UtilisateurRepository;
import jakarta.servlet.http.HttpServletResponse;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.http.MediaType;
import org.springframework.security.config.annotation.method.configuration.EnableMethodSecurity;
import org.springframework.security.config.annotation.web.builders.HttpSecurity;
import org.springframework.security.config.annotation.web.configuration.EnableWebSecurity;
import org.springframework.security.config.http.SessionCreationPolicy;
import org.springframework.security.crypto.bcrypt.BCryptPasswordEncoder;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.security.web.SecurityFilterChain;
import org.springframework.security.web.authentication.UsernamePasswordAuthenticationFilter;
import org.springframework.web.cors.CorsConfiguration;
import org.springframework.web.cors.CorsConfigurationSource;
import org.springframework.web.cors.UrlBasedCorsConfigurationSource;

import java.util.List;

/**
 * Chaîne de sécurité de l'API : jetons JWT stateless (§16.1), permissions
 * appliquées au niveau méthode via {@code @PreAuthorize} (§16.2 — voir les
 * contrôleurs, ex. RapportJournalierController) en plus des vérifications
 * déjà faites côté Flutter. Un contrôle uniquement côté mobile serait
 * contournable par un appel direct à l'API ; c'est cette couche qui fait
 * foi.
 *
 * Seules /api/auth/** (connexion/inscription), /api/entreprises (dépôt
 * public de dossier d'inscription — legacy) et /api/demandes-entreprise
 * (dépôt public d'une demande de création d'entreprise) restent
 * accessibles sans authentification. Tout le reste de /api/** exige un
 * jeton valide ; les permissions fines sont ensuite vérifiées par les
 * annotations @PreAuthorize de chaque contrôleur.
 */
@Configuration
@EnableWebSecurity
@EnableMethodSecurity(prePostEnabled = true)
public class SecurityConfig {

    private final JwtService jwtService;
    private final UtilisateurRepository utilisateurRepository;
    private final ObjectMapper objectMapper = new ObjectMapper().findAndRegisterModules();

    public SecurityConfig(JwtService jwtService, UtilisateurRepository utilisateurRepository) {
        this.jwtService = jwtService;
        this.utilisateurRepository = utilisateurRepository;
    }

    @Bean
    public PasswordEncoder passwordEncoder() {
        return new BCryptPasswordEncoder();
    }

    @Bean
    public SecurityFilterChain filterChain(HttpSecurity http) throws Exception {
        http
                .csrf(csrf -> csrf.disable())
                .cors(cors -> cors.configurationSource(corsConfigurationSource()))
                .sessionManagement(sm -> sm.sessionCreationPolicy(SessionCreationPolicy.STATELESS))
                .authorizeHttpRequests(auth -> auth
                        .requestMatchers("/api/auth/**").permitAll()
                        .requestMatchers(org.springframework.http.HttpMethod.POST, "/api/entreprises").permitAll()
                        .requestMatchers(org.springframework.http.HttpMethod.POST, "/api/demandes-entreprise").permitAll()
                        .requestMatchers("/actuator/health").permitAll()
                        .anyRequest().authenticated()
                )
                .exceptionHandling(ex -> ex
                        .authenticationEntryPoint((request, response, authException) ->
                                ecrireErreur(response, 401, "Authentification requise",
                                        "Un jeton d'authentification valide est requis pour accéder à cette ressource."))
                        .accessDeniedHandler((request, response, accessDeniedException) ->
                                ecrireErreur(response, 403, "Accès refusé",
                                        "Votre rôle ne dispose pas des permissions nécessaires pour cette action."))
                )
                .addFilterBefore(
                        new JwtAuthenticationFilter(jwtService, utilisateurRepository),
                        UsernamePasswordAuthenticationFilter.class
                );

        return http.build();
    }

    private CorsConfigurationSource corsConfigurationSource() {
        CorsConfiguration configuration = new CorsConfiguration();
        configuration.setAllowedOriginPatterns(List.of("*"));
        configuration.setAllowedMethods(List.of("GET", "POST", "PUT", "PATCH", "DELETE", "OPTIONS"));
        configuration.setAllowedHeaders(List.of("*"));
        UrlBasedCorsConfigurationSource source = new UrlBasedCorsConfigurationSource();
        source.registerCorsConfiguration("/**", configuration);
        return source;
    }

    private void ecrireErreur(jakarta.servlet.ServletResponse servletResponse, int statut, String erreur, String message)
            throws java.io.IOException {
        HttpServletResponse response = (HttpServletResponse) servletResponse;
        response.setStatus(statut);
        response.setContentType(MediaType.APPLICATION_JSON_VALUE);
        response.getWriter().write(objectMapper.writeValueAsString(ApiError.of(statut, erreur, message)));
    }
}
