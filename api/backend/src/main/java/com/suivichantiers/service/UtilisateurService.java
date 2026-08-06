package com.suivichantiers.service;

import com.suivichantiers.dto.UtilisateurDto;
import com.suivichantiers.dto.UtilisateurRequest;
import com.suivichantiers.exception.BadRequestException;
import com.suivichantiers.exception.ResourceNotFoundException;
import com.suivichantiers.mapper.DtoMapper;
import com.suivichantiers.model.Entreprise;
import com.suivichantiers.model.Role;
import com.suivichantiers.model.Utilisateur;
import com.suivichantiers.model.enums.RoleType;
import com.suivichantiers.repository.EntrepriseRepository;
import com.suivichantiers.repository.RoleRepository;
import com.suivichantiers.repository.UtilisateurRepository;
import com.suivichantiers.util.EnumMapper;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.List;

@Service
@Transactional(readOnly = true)
public class UtilisateurService {

    private final UtilisateurRepository utilisateurRepository;
    private final RoleRepository roleRepository;
    private final EntrepriseRepository entrepriseRepository;

    public UtilisateurService(UtilisateurRepository utilisateurRepository,
                               RoleRepository roleRepository,
                               EntrepriseRepository entrepriseRepository) {
        this.utilisateurRepository = utilisateurRepository;
        this.roleRepository = roleRepository;
        this.entrepriseRepository = entrepriseRepository;
    }

    public List<UtilisateurDto> listerTous() {
        return utilisateurRepository.findAll().stream().map(DtoMapper::toDto).toList();
    }

    public UtilisateurDto obtenirParId(Long id) {
        return DtoMapper.toDto(trouverEntite(id));
    }

    Utilisateur trouverEntite(Long id) {
        return utilisateurRepository.findById(id)
                .orElseThrow(() -> ResourceNotFoundException.of("Utilisateur", id));
    }

    @Transactional
    public UtilisateurDto mettreAJour(Long id, UtilisateurRequest request) {
        Utilisateur u = trouverEntite(id);
        u.setNom(request.nom());
        u.setPrenom(request.prenom());
        u.setEmail(request.email());
        u.setTelephone(request.telephone());
        if (request.role() != null) {
            RoleType nouveauRole = EnumMapper.roleFromDart(request.role());
            if (nouveauRole == RoleType.SUPER_ADMIN) {
                // La promotion/rétrogradation Super Admin passe uniquement par
                // l'interface d'administration web (AdminAuthController), pas
                // par cette route générique de gestion des utilisateurs.
                throw new BadRequestException(
                        "Le rôle Super Admin ne peut pas être attribué via cette route ; " +
                        "utilisez l'interface d'administration web dédiée.");
            }
            u.setRole(trouverOuCreerRole(nouveauRole));
        }
        if (request.entrepriseId() != null) {
            if (request.entrepriseId().isBlank()) {
                u.setEntreprise(null);
            } else {
                Entreprise entreprise = entrepriseRepository.findById(Long.valueOf(request.entrepriseId()))
                        .orElseThrow(() -> ResourceNotFoundException.of("Entreprise", request.entrepriseId()));
                u.setEntreprise(entreprise);
            }
        }
        if (request.actif() != null) {
            u.setActif(request.actif());
        }
        return DtoMapper.toDto(utilisateurRepository.save(u));
    }

    @Transactional
    public void supprimer(Long id) {
        if (!utilisateurRepository.existsById(id)) {
            throw ResourceNotFoundException.of("Utilisateur", id);
        }
        utilisateurRepository.deleteById(id);
    }

    @Transactional
    Role trouverOuCreerRole(RoleType type) {
        return roleRepository.findByNom(type)
                .orElseGet(() -> {
                    Role r = new Role();
                    r.setNom(type);
                    return roleRepository.save(r);
                });
    }
}
