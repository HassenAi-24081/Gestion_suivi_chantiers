package com.suivichantiers.security;

import com.fasterxml.jackson.databind.ObjectMapper;
import com.suivichantiers.exception.ApiError;
import com.suivichantiers.model.Utilisateur;
import com.suivichantiers.repository.UtilisateurRepository;
import io.jsonwebtoken.Claims;
import jakarta.servlet.FilterChain;
import jakarta.servlet.ServletException;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import org.springframework.http.MediaType;
import org.springframework.lang.NonNull;
import org.springframework.security.authentication.UsernamePasswordAuthenticationToken;
import org.springframework.security.core.context.SecurityContextHolder;
import org.springframework.web.filter.OncePerRequestFilter;

import java.io.IOException;
import java.util.Optional;

/**
 * Filtre exécuté une fois par requête : extrait le jeton JWT de l'en-tête
 * {@code Authorization: Bearer <token>}, le valide, recharge l'utilisateur
 * correspondant en base (rôle + permissions à jour) et peuple le
 * {@link SecurityContextHolder} avec un {@link AuthenticatedUser}. Les
 * requêtes vers /api/auth/** n'ont pas besoin de jeton (voir SecurityConfig)
 * et traversent ce filtre sans authentification.
 */
public class JwtAuthenticationFilter extends OncePerRequestFilter {

    private final JwtService jwtService;
    private final UtilisateurRepository utilisateurRepository;
    private final ObjectMapper objectMapper = new ObjectMapper().findAndRegisterModules();

    public JwtAuthenticationFilter(JwtService jwtService, UtilisateurRepository utilisateurRepository) {
        this.jwtService = jwtService;
        this.utilisateurRepository = utilisateurRepository;
    }

    @Override
    protected void doFilterInternal(
            @NonNull HttpServletRequest request,
            @NonNull HttpServletResponse response,
            @NonNull FilterChain filterChain
    ) throws ServletException, IOException {
        String header = request.getHeader("Authorization");

        if (header == null || !header.startsWith("Bearer ")) {
            filterChain.doFilter(request, response);
            return;
        }

        String token = header.substring(7);
        Claims claims = jwtService.verifierEtExtraire(token);
        if (claims == null) {
            ecrireErreur(response, 401, "Jeton invalide ou expiré", "Veuillez vous reconnecter.");
            return;
        }

        Long utilisateurId = jwtService.extraireUtilisateurId(claims);
        Optional<Utilisateur> utilisateurOpt = utilisateurRepository.findById(utilisateurId);
        if (utilisateurOpt.isEmpty() || !utilisateurOpt.get().isActif()) {
            ecrireErreur(response, 401, "Compte introuvable ou désactivé", "Veuillez vous reconnecter.");
            return;
        }

        AuthenticatedUser principal = new AuthenticatedUser(utilisateurOpt.get());
        var authentication = new UsernamePasswordAuthenticationToken(
                principal, null, principal.getAuthorities());
        SecurityContextHolder.getContext().setAuthentication(authentication);

        filterChain.doFilter(request, response);
    }

    private void ecrireErreur(HttpServletResponse response, int statut, String erreur, String message)
            throws IOException {
        response.setStatus(statut);
        response.setContentType(MediaType.APPLICATION_JSON_VALUE);
        response.getWriter().write(objectMapper.writeValueAsString(ApiError.of(statut, erreur, message)));
    }
}
