# Parcours DFIR — suivi de rédaction et validation

Dernière mise à jour : 31/12/2026. Objectif documentaire initial : 50 fiches, dont 30 rédigées dans les branches de travail. Cette progression ne mesure pas la validation pratique.

| Lot | Fiches | Index / point d'entrée | Rédaction | Validation en VM |
|---|---|---|---|---|
| 001 | 001–005 | [README — lot 001](README.md#parcours-de-formation--lot-001-brouillon) | Rédigé | À réaliser |
| 002 | 006–010 | [README — lot 002](README.md#parcours-de-formation--lot-002-brouillon) | Rédigé | À réaliser |
| 003 | 011–015 | [Index 003](DFIR-Lot-003-index.md) | Rédigé | À réaliser |
| 004 | 016–020 | [Index 004](DFIR-Lot-004-index.md) | Rédigé | À réaliser |
| 005 | 021–025 | [Index 005](DFIR-Lot-005-index.md) | Rédigé | À réaliser |
| 006 | 026–030 | [Index 006](DFIR-Lot-006-index.md) | Rédigé | À réaliser |
| 007–010 | 031–050 | À définir | À produire | À réaliser |

## Ordre de revue et d'intégration

Les pull requests sont empilées : chaque lot cible la branche du lot précédent, le lot 001 ciblant main. Examiner dans l'ordre 001 → 006. Avant intégration, vérifier la cible et les différences de chaque PR. Si une PR antérieure est fusionnée, vérifier et, si nécessaire, retargeter la suivante vers main pour n'intégrer que ses changements. Ne pas supprimer une branche dont une PR ultérieure dépend. Les fusions restent soumises à l'accord du mainteneur et à la politique de validation retenue.

## Critères de passage à un contenu validé

- Références techniques relues, version des outils documentée.
- Exercices exécutés sur VM autorisée ; résultats observés consignés, erreurs incluses.
- Données fictives ou anonymisées exclusivement ; aucun dump RAM réel, secret ou identifiant client.
- Empreintes des jeux de test et sorties, commandes, build et date consignées.
- Conclusion séparant observations, hypothèses et limites.
- Vérification des liens et revue de la PR.

Un import Obsidian réussi confirme la distribution des notes, pas la validation des laboratoires. Les importateurs spécifiques des lots sont disponibles dans tools/obsidian à partir du lot 005. Ils contrôlent les archives distribuées et n'écrasent pas les notes existantes.
