"""Appends catalogue / shop / bank strings to localization/strings.csv. Idempotent."""
import csv, io
ROWS = {}
def add(k, en, fr): ROWS[k] = (en, fr)

DRINKS = {
 "beer_wheat": ("Wheat Beer", "Bière de blé"), "beer_frost": ("Frost Lager", "Blonde glacée"),
 "beer_sheriff": ("Sheriff's Ale", "Ale du Shérif"), "beer_clover": ("Lucky Clover Beer", "Bière Trèfle"),
 "beer_classic": ("Classic Lager", "Blonde classique"), "beer_amber": ("Amber Ale", "Ale ambrée"),
 "beer_longhorn": ("Longhorn Stout", "Stout Longhorn"), "beer_dark": ("Midnight Porter", "Porter de minuit"),
 "whiskey_cactus": ("Cactus Whiskey", "Whisky Cactus"), "whiskey_cowboy": ("Cowboy Whiskey", "Whisky du Cowboy"),
 "whiskey_barrel": ("Barrel Reserve", "Réserve en fût"), "whiskey_gold_star": ("Gold Star Whiskey", "Whisky Étoile d'Or"),
 "whiskey_longhorn": ("Longhorn Whiskey", "Whisky Longhorn"), "whiskey_stallion": ("Black Stallion", "Étalon noir"),
 "whiskey_mountain": ("Mountain Malt", "Malt des montagnes"), "whiskey_outlaw": ("Outlaw Whiskey", "Whisky du Hors-la-loi"),
 "cocktail_copper": ("Copper Lime", "Citron vert cuivré"), "cocktail_blue": ("Blue Tropical", "Bleu tropical"),
 "cocktail_orange": ("Desert Orange", "Orange du désert"), "cocktail_margarita": ("Prickly Margarita", "Margarita piquante"),
 "cocktail_sunrise": ("Prairie Sunrise", "Aube de la prairie"), "cocktail_cherry": ("Cherry Sour", "Cerise acidulée"),
 "cocktail_mint": ("Mint Julep", "Julep à la menthe"), "cocktail_red": ("Red Martini", "Martini rouge"),
 "craft_chili": ("Chili Spirit", "Eau-de-vie pimentée"), "craft_vanilla": ("Vanilla Spirit", "Eau-de-vie vanille"),
 "craft_moonshine": ("Moonshine", "Alcool de contrebande"), "craft_cacao": ("Honey Spirit", "Eau-de-vie au miel"),
 "craft_herbal": ("Herbal Tonic", "Tonique aux herbes"), "craft_lavender": ("Lavender Spirit", "Eau-de-vie lavande"),
 "craft_agave": ("Blue Agave", "Agave bleu"), "craft_cherry": ("Cherry Brandy", "Eau-de-vie de cerise"),
 "legend_royal": ("Royal Reserve", "Réserve royale"), "legend_fire": ("Dragon Fire", "Feu du dragon"),
 "legend_skull": ("Skull Spirit", "Esprit du crâne"), "legend_vortex": ("Vortex", "Vortex"),
 "legend_ice": ("Glacier Spirit", "Esprit glacier"), "legend_cosmic": ("Cosmic Nectar", "Nectar cosmique"),
 "legend_sun": ("Sun Elixir", "Élixir solaire"), "legend_amethyst": ("Amethyst Wine", "Vin d'améthyste"),
}
for k, (en, fr) in DRINKS.items(): add("DR_" + k.upper(), en, fr)
ING = {"hops": ("Hops", "Houblon"), "wheat": ("Wheat", "Blé"), "grapes": ("Grapes", "Raisin"), "sugar": ("Sugar", "Sucre"),
 "lime": ("Lime", "Citron vert"), "orange": ("Orange", "Orange"), "mint": ("Mint", "Menthe"), "cherries": ("Cherries", "Cerises"),
 "vanilla": ("Vanilla", "Vanille"), "cinnamon": ("Cinnamon", "Cannelle"), "chili": ("Chili", "Piment"), "coffee": ("Coffee", "Café"),
 "cacao": ("Cacao", "Cacao"), "blueberries": ("Blueberries", "Myrtilles")}
for k, (en, fr) in ING.items(): add("ING_" + k.upper(), en, fr)
CONT = {"tankard": ("Tankard", "Chope"), "pint": ("Pint glass", "Verre pinte"), "shot": ("Shot glass", "Verre à shot"),
 "rocks": ("Rocks glass", "Verre à whisky"), "wine": ("Wine glass", "Verre à vin"), "snifter": ("Snifter", "Verre ballon"),
 "coupe": ("Coupe glass", "Coupe"), "flask": ("Hip flask", "Gourde")}
for k, (en, fr) in CONT.items(): add("CONT_" + k.upper(), en, fr)

for k, en, fr in [
 ("PROMPT_MENU", "Open the bar menu", "Ouvrir la carte du bar"),
 ("BAR_TITLE", "Bar menu", "Carte du bar"), ("BAR_STOCK", "In stock: %d", "En stock : %d"),
 ("BAR_TAKE", "Take", "Prendre"), ("BAR_MIX", "Mix a batch", "Préparer un lot"), ("BAR_MIXING", "Mixing: %ds", "Préparation : %d s"),
 ("BAR_HINT", "Mix batches from ingredients, or buy ready-made crates. The three house taps never run out.", "Préparez des lots avec des ingrédients ou achetez des caisses. Les trois fûts de la maison ne tarissent jamais."),
 ("BAR_EMPTY", "Nothing on the shelf yet. Visit the general store.", "Rien sur l'étagère. Passez au magasin général."),
 ("NOTE_BREWED", "A batch is ready: %d x %s", "Un lot est prêt : %d x %s"),
 ("NOTE_PARCEL", "A parcel for the saloon arrived at the station.", "Un colis pour le saloon est arrivé à la gare."),
 ("NOTE_BANK_OK", "Done.", "C'est fait."),
 ("MIX_BUSY", "Already mixing this one.", "Déjà en préparation."), ("MIX_NO_GLASS", "You need the right glass first.", "Il faut d'abord le bon verre."),
 ("MIX_NO_INGREDIENTS", "Missing ingredients.", "Ingrédients manquants."), ("LOCK_GENERIC", "Not available.", "Indisponible."),
 ("LOCK_REP", "Needs more reputation", "Réputation insuffisante"), ("LOCK_DAY", "Available later", "Disponible plus tard"),
 ("LOCK_LICENSE_SPIRITS", "Needs the spirits license (sheriff)", "Licence des spiritueux requise (shérif)"),
 ("LOCK_LICENSE_LEGENDARY", "Needs the legendary license (sheriff)", "Licence légendaire requise (shérif)"),
 ("RARITY_COMMON", "common", "commun"), ("RARITY_RARE", "rare", "rare"), ("RARITY_EPIC", "epic", "épique"), ("RARITY_LEGENDARY", "legendary", "légendaire"),
 ("SHOP_TITLE", "General Store", "Magasin général"), ("SHOP_TAB_ING", "Ingredients", "Ingrédients"), ("SHOP_TAB_DRINKS", "Ready-made", "Prêt à servir"),
 ("SHOP_TAB_GLASS", "Glassware", "Verrerie"), ("SHOP_TAB_DECOR", "Saloon upgrades", "Améliorations"),
 ("SHOP_PACK", "%d for $%d", "%d pour %d $"), ("SHOP_OWNED", "Owned", "Possédé"), ("SHOP_BUY", "Buy $%d", "Acheter %d $"),
 ("SHOP_HAVE", "You have: %d", "Vous avez : %d"), ("SHOP_CLOSE", "Close", "Fermer"), ("SHOP_RECIPE", "Recipe: %s", "Recette : %s"),
 ("BANK_TITLE", "Frontier Bank", "Banque de la Frontière"), ("BANK_CASH", "Cash: $%d", "Liquide : %d $"), ("BANK_SAVED", "Deposited: $%d (+3%% per day)", "Déposé : %d $ (+3 %% par jour)"),
 ("BANK_LOAN", "Loan: $%d (+10%% per day)", "Prêt : %d $ (+10 %% par jour)"), ("BANK_DEPOSIT", "Deposit $50", "Déposer 50 $"),
 ("BANK_WITHDRAW", "Withdraw $50", "Retirer 50 $"), ("BANK_BORROW", "Borrow $100", "Emprunter 100 $"), ("BANK_REPAY", "Repay $100", "Rembourser 100 $"),
 ("BANK_CLOSED_NOTE", "The bank is closed.", "La banque est fermée."),
 ("POST_TITLE", "Post Office", "Bureau de poste"), ("POST_HINT", "Order a crate of %d servings: 20%% cheaper than the store, it comes by the next train.", "Commandez une caisse de %d verres : 20 %% moins cher qu'au magasin, elle arrive par le prochain train."),
 ("POST_ORDER", "Order $%d", "Commander %d $"), ("POST_INTRANSIT", "Crates on their way: %d", "Caisses en route : %d"), ("POST_LETTER", "Read a letter", "Lire une lettre"),
 ("STATION_TITLE", "Train Station", "Gare"), ("STATION_NEXT", "Next train: %s", "Prochain train : %s"), ("STATION_PARCELS", "Parcels waiting: %d", "Colis en attente : %d"),
 ("STATION_COLLECT", "Collect parcels", "Retirer les colis"), ("STATION_COLLECTED", "Collected %d servings.", "%d verres récupérés."), ("STATION_NONE", "No parcels.", "Aucun colis."),
 ("STATION_TIMES", "Trains stop at: %s", "Arrêts du train : %s"),
 ("HOTEL_TITLE", "Hotel", "Hôtel"), ("HOTEL_TRAVELERS", "Travelers in town: %d", "Voyageurs en ville : %d"), ("HOTEL_REST", "Take a nap until the saloon opens ($%d)", "Faire une sieste jusqu'à l'ouverture (%d $)"),
 ("HOTEL_NOREST", "The saloon is already open.", "Le saloon est déjà ouvert."),
 ("SHERIFF_TITLE", "Sheriff's Office", "Bureau du shérif"), ("SHERIFF_REP", "Your reputation: %.1f / 5", "Votre réputation : %.1f / 5"),
 ("LICENSE_SPIRITS", "Spirits license", "Licence des spiritueux"), ("LICENSE_LEGENDARY", "Legendary license", "Licence légendaire"),
 ("LICENSE_DESC", "Needs reputation %.1f", "Réputation requise : %.1f"),
 ("CHURCH_TITLE", "Chapel", "Chapelle"), ("CHURCH_DONATE", "Leave a $10 offering (reputation +)", "Faire une offrande de 10 $ (réputation +)"),
 ("CHURCH_DONE", "The preacher thanks you.", "Le prédicateur vous remercie."),
 ("ARCH_PREACHER", "Preacher", "Prédicateur"),
 ("PROMPT_SERVICES", "Open the counter", "Ouvrir le comptoir"),
]: add(k, en, fr)

def main():
    p = "localization/strings.csv"
    existing = list(csv.reader(open(p, encoding="utf-8", newline="")))
    have = {r[0] for r in existing if r}
    out = io.StringIO(); w = csv.writer(out, lineterminator="\n"); n = 0
    for k, (en, fr) in ROWS.items():
        if k not in have: w.writerow([k, en, fr]); n += 1
    data = open(p, encoding="utf-8", newline="").read()
    if data and not data.endswith("\n"): data += "\n"
    open(p, "w", encoding="utf-8", newline="").write(data + out.getvalue())
    print("added", n, "strings")
main()
