# Project Coding Rules (IBMi SIGMA)

## Conventions de nommage obligatoires

### Variables

#### Format général

- **camelCase** pour tous les noms de variables
- Noms explicites et descriptifs

#### Suffixes obligatoires

- **`_i`** : Paramètres d'entrée (Input)
- **`_o`** : Paramètres de sortie (Output)
- **`_w`** : Variables de travail (Work)

## Compilation

- La compilation des composants se fait par la commande ARCAD ACPLOBJ uniquement. Par exemple ACPLOBJ OBJ({objet}) CPLTYPE(*RPGLE) SRCLIB({srclib}) SRCFILE({srcfile}) DTANEWPF(*RPL) XREFLIST(*YES)
- Ne pas proposer d'autres commandes de compilation, ni des commandes SQL pour créer des objets.

## Règles de génération de code non-évidentes

### Noms courts et longs obligatoires pour tous les composants SQL

Tous les composants SQL (fonctions, procédures, vues) doivent avoir :

- **Nom court** : Nom du source (max 10 caractères)
- **Nom long** : Nom descriptif complet

## Bonnes pratiques

### Nommage

#### Variables

1. ✅ Toujours utiliser camelCase
2. ✅ Suffixes obligatoires : `_i`, `_o`, `_w`
3. ✅ Noms explicites et descriptifs
4. ❌ Pas d'abréviations obscures
5. ❌ Pas de noms génériques (temp, var, data)

#### Sources

1. ✅ Maximum 10 caractères
2. ✅ Noms significatifs même courts
3. ✅ Au moins 30 % de commentaires
4. ❌ Pas d'espaces ni caractères spéciaux

#### Composants SQL

1. ✅ Nom court (SPECIFIC) : max 10 caractères
2. ✅ Nom long descriptif complet
3. ✅ Documentation complète

### Structure de code

#### RPG free

1. ✅ En-tête complet avec description
2. ✅ Documentation des paramètres
3. ✅ Exemples d'appel fournis
4. ✅ Variables de travail déclarées en début
5. ✅ Constantes pour les valeurs fixes
6. ✅ Validation des paramètres d'entrée
7. ✅ Gestion des erreurs appropriée
8. ✅ Commentaires pertinents dans le code

#### SQL

1. ✅ En-tête complet avec historique
2. ✅ Documentation des paramètres et retour
3. ✅ Exemples d'appel ET tests unitaires
4. ✅ Variables de travail avec suffixe `_w`
5. ✅ Validation des paramètres d'entrée
6. ✅ Gestion des erreurs avec handlers
7. ✅ COMMENT et LABEL sur les composants

### Tests et exemples

#### Exemples d'appel obligatoires

1. ✅ Au moins 2 exemples par composant
2. ✅ Cas nominal et cas d'erreur
3. ✅ Résultats attendus documentés
4. ✅ Contexte d'utilisation expliqué

#### Tests unitaires (SQL)

1. ✅ Au moins 3 tests par composant
2. ✅ Test du cas nominal
3. ✅ Test des cas d'erreur
4. ✅ Test des cas limites
5. ✅ Résultats attendus spécifiés

### Performance

#### RPG free

1. ✅ Utiliser les built-in functions (%scan, %subst, etc.)
2. ✅ Éviter les boucles imbriquées
3. ✅ Déclarer les constantes avec dcl-c
4. ✅ Utiliser CONST pour les paramètres en lecture seule

#### SQL

1. ✅ Utiliser COALESCE pour gérer les NULL
2. ✅ Indexer les colonnes utilisées dans WHERE
3. ✅ Éviter SELECT * en production
4. ✅ Utiliser DETERMINISTIC quand applicable
5. ✅ Spécifier READS/MODIFIES SQL DATA

#### Général
- RPG free coding standards
- SQL performance best practices
- IBMi naming conventions
- Testing strategies for RPGUnit 