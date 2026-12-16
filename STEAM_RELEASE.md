# STEAM RELEASE CHECKLIST (nothing submitted)

Updated 2026-12-16. Claude never creates accounts, pays or publishes: those lines are the owner's.

## Owner
- [ ] Steamworks partner account, app fee, App ID, tax and banking details
- [ ] Price and dates
- [ ] Licences: Sketchfab pages (assets/ref-models/REF_MODELS.md), Freesound / ZapSplat sounds, weapon and cloud packs, origin of the logo (ASSET_LICENSES.md)
- [ ] Name to print in the credits (now "FoxysONE")
- [ ] Trailer (30-90 s), store capsule art (header 920x430, small 462x174, main 1232x706, vertical 748x896, library 600x900, hero 3840x1240, logo)
- [ ] Check the sizes above and the survey wording against the current Steamworks documentation when filling the forms

## Game
- [x] Credits screen: models, sounds, fonts, Godot licence, AI note (scripts/ui/credits_panel.gd)
- [x] Demo build, days 1 to 3 (`tools/export_demo.ps1`); its save carries on in the full game
- [x] 1920x1080 screenshots, a first set: docs/steam/ (tests/capture_steam.tscn)
- [x] Store texts FR / EN (below, drafts)
- [x] In-game achievements (Progression.ACHIEVEMENTS)
- [ ] GodotSteam (App ID, overlay, achievements, lobbies and invites): external install, needs the owner's go-ahead and the App ID
- [ ] Test the exe on a clean machine

## Content survey: what the game really contains
The older line "no gambling" was wrong since the cellar casino and the weed garden.

- **Alcohol**: running a saloon is the game. Invented drinks and beer are served and drunk; the player can get drunk and pass out.
- **Tobacco**: cigars and cigarettes are sold and smoked.
- **Drugs**: a cannabis garden (grow, roll, smoke, sell joints), visible effects on the player and customers, comic tone. No real-world instructions.
- **Simulated gambling**: roulette, blackjack, dice and poker in the cellar, played with the game's money only. Nothing can be bought with real money, nothing can be cashed out.
- **Violence**: cartoon. Duels, slaps, a broom, darts, raids and robberies. No blood, nobody dies.
- **Sexual content / nudity**: none intended. **Strong language**: none.
- **Online**: co-op by direct connection, up to 4 players, no chat, no account, no data collected by the game. The host's internet address is shown to the host so friends can join.

The cannabis and the simulated gambling will raise the age rating (and can restrict some countries): an owner decision if a lower rating matters.

## AI content disclosure (draft, pre-generated content)
> Some of the game's images (textures, interface art and illustrations) were generated with an AI image tool and then selected and edited. The code, the 3D model generators and the synthesized sounds and music were written with the help of an AI assistant. The game generates nothing with AI while it runs.

If the logo is AI-generated too (to confirm), it is covered by the first sentence.

## Short description
**EN** (max 300 characters)
> Inherit a saloon, a debt and a town that drinks too much. Mix invented drinks, calm troublemakers, survive raids, a tornado and an inspector with no sense of smell. Alone or with up to three friends, you have thirty days to save Dusty Spur.

**FR**
> Vous héritez d'un saloon, d'une dette et d'une ville qui boit trop. Préparez des boissons inventées, calmez les bagarreurs, survivez aux pillards, à une tornade et à l'inspecteur. Seul ou jusqu'à quatre, vous avez trente jours pour sauver Dusty Spur.

## Long description
**EN**
> **How to Drink** is a first-person saloon game set in a Wild West that does not take itself seriously.
>
> - **Run the place.** Serve, wash the mugs, mix your own drinks, hire help, let the rooms upstairs.
> - **Arrange it.** Place tables, rugs and trophies where you like.
> - **Hold the town.** Monday raiders, a train robbery, a tornado, a Baron who wants to buy you out: every problem has several ways out, few of them dignified.
> - **Know the regulars.** Nineteen townsfolk with their routines, grudges and, for some, a story they only tell a friend.
> - **Look around.** A stable, a mine, a cellar with card tables, a garden behind the wall, twelve curiosities hidden outside town.
> - **Play together.** Up to four players in one saloon. The host carries the story; friends serve, buy, build and settle fights.
>
> Eight endings. One of them is a train.

**FR**
> **How to Drink** est un jeu de saloon à la première personne, dans un Far West qui ne se prend pas au sérieux.
>
> - **Tenez la maison.** Servez, lavez les chopes, préparez vos boissons, embauchez, louez les chambres.
> - **Aménagez-la.** Tables, tapis et trophées se posent où vous voulez.
> - **Tenez la ville.** Les pillards du lundi, une attaque de train, une tornade, un baron qui veut vous racheter : chaque problème a plusieurs issues, rarement dignes.
> - **Connaissez les habitués.** Dix-neuf habitants, leurs routines, leurs rancunes et, pour certains, une histoire qu'ils ne racontent qu'à un ami.
> - **Fouillez.** Une écurie, une mine, une cave avec des tables de jeu, un jardin derrière le mur, douze curiosités cachées hors de la ville.
> - **Jouez ensemble.** Jusqu'à quatre dans le même saloon. L'hôte porte l'histoire ; les amis servent, achètent, aménagent et calment les bagarres.
>
> Huit fins. L'une d'elles est un train.
