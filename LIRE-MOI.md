# BloxTrace 1.1 • Roblox Studio

## Installation locale sous Windows

1. Ferme Studio et ouvre le dossier %LOCALAPPDATA%\Roblox\Plugins dans l’Explorateur. Crée le dossier Plugins si nécessaire.
2. Copie uniquement BloxTrace.rbxm dans ce dossier. Le fichier rbxmx est une variante XML du même plugin. Garde une seule copie.
3. Relance Studio, ouvre Demo.rbxlx puis clique sur BloxTrace dans Plugins. Pour désinstaller, ferme Studio et retire le fichier du dossier des plugins.

## Démo reproductible

Dans Journal, désactive l’historique, colle le contenu de demo/Output.txt et choisis Appliquer et analyser. Les erreurs sont simulées, les identifiants sont des exemples. Aucun achat ni accès réseau du plugin n’est nécessaire.

| ID | Résultat attendu |
| --- | --- |
| 390457804 | Son Workspace.Demo.Rain et ligne 1 de ServerStorage.Example |
| 12345678 | Animation Workspace.Demo.Sprint, accès à vérifier |
| 7777 | Message sans emplacement connu |

Si Studio permet la lecture du script, attends trois correspondances signalées et une sans source. Le total des objets peut varier. Le filtre Scripts isole le module. Clique sur une ligne pour ouvrir le détail et accéder à son emplacement. Si tu utilises l’historique, celui-ci peut contenir des messages anciens. Désactive-le et colle un extrait récent pour confirmer.

Pour tester une correction, sélectionne Rain dans les résultats, indique un autre ID de son que tu contrôles, puis utilise Prévisualiser et Confirmer. Vérifie la propriété SoundId puis utilise Ctrl+Z et relance l’analyse. Le plugin ne change qu’une propriété à la fois et ne réécrit jamais le code. Les autorisations et le type de la nouvelle ressource restent à vérifier.

JSON affiche les résultats du filtre actif. Copie chaque bloc dans l’ordre, sans séparateur. Les chemins et identifiants peuvent être privés. Relis le rapport avant partage.

## Validation

Ouvre Checks.rbxlx à part et lance Play avec la fenêtre Output visible. Le message attendu est « BloxTrace: 23 checks passed ». Ces tests couvrent le moteur avec un historique simulé. Ils ne valident pas les contrôles de l’interface. Les deux scènes sont indépendantes de tes jeux.

Les 23 contrôles du moteur ont réussi en Luau dans Studio. Le brouillon 1.1 a été testé depuis la barre Plugins sur une scène privée. Le test a confirmé la détection du son archivé dans Rain et Example, la sélection dans Explorer, la navigation vers le script, le remplacement et son annulation avec Ctrl+Z. La fenêtre s’ouvre désormais en mode flottant. Pour installer la version autonome, utilise une seule copie du plugin et retire l’ancienne version de ce dossier si nécessaire.

## Limites

L’analyse repose sur des identifiants explicites et des mots-clés. Une correspondance textuelle peut être un commentaire. Les identifiants calculés, les objets créés à l’exécution et les propriétés non prises en charge peuvent échapper à la recherche. Un diagnostic décrit les messages analysés et ne vérifie pas l’état en ligne. L’analyse peut être partielle si des lectures sont refusées. Aucune saisie du journal n’est enregistrée sur disque par le plugin.
