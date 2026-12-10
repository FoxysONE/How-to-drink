"""Appends the townsfolk strings (dialogue, chat, hints) to localization/strings.csv. Idempotent."""
import csv, io, sys
ROWS = {}
def add(k, en, fr): ROWS[k] = (en, fr)

add("PROMPT_TALK", "Talk to %s", "Parler à %s")
add("VISITOR_NAME", "Traveler", "Voyageur")
add("DLG_CHAT", "Chat", "Discuter")
add("DLG_ASK", "Ask about the town", "Demander des nouvelles")
add("DLG_BYE", "Goodbye", "Au revoir")
add("DLG_FRIEND", "%s likes you a little more.", "%s vous apprécie un peu plus.")
for i, (en, fr) in enumerate([
    ("Hot enough to fry an egg on a hat.", "Il fait assez chaud pour cuire un oeuf sur un chapeau."),
    ("Heard the train is on time today. Miracle.", "Il paraît que le train est à l'heure. Un miracle."),
    ("That saloon pours a fair drink these days.", "Ce saloon sert de bonnes boissons ces temps-ci."),
    ("My boots are older than this town.", "Mes bottes sont plus vieilles que cette ville."),
    ("Dust, dust and more dust.", "De la poussière, de la poussière et encore de la poussière."),
    ("Saw a coyote by the water tower last night.", "J'ai vu un coyote près du château d'eau cette nuit."),
    ("Prices are up again at the store.", "Les prix ont encore augmenté au magasin."),
    ("Fine evening for a sarsaparilla.", "Belle soirée pour une salsepareille."),
    ("They say there is gold in them hills.", "On dit qu'il y a de l'or dans ces collines."),
    ("Mind the sheriff, he is in a mood.", "Méfie-toi du shérif, il est d'humeur."),
    ("Have you tried the Cactus Fizz?", "Tu as goûté le Cactus Fizz ?"),
    ("My horse has better manners than my cousin.", "Mon cheval a meilleures manières que mon cousin."),
    ("Rain is a rumour out here.", "La pluie n'est qu'une rumeur par ici."),
    ("Sunset is the best part of the day.", "Le coucher de soleil est le meilleur moment de la journée."),
], 1):
    add("CHAT_%d" % i, en, fr)

JOBS = {
 "sheriff": ("Sheriff", "Shérif", "My door is always open. Troublemakers end up in the cell.", "Ma porte est toujours ouverte. Les fauteurs de troubles finissent en cellule."),
 "bank": ("Banker", "Banquier", "Deposits, loans, upgrades. Ask me at the counter, 9 to 18.", "Dépôts, prêts, améliorations. Au comptoir, de 9 h à 18 h."),
 "barber": ("Barber", "Barbier", "A fresh shave and a new look, right here in the chair.", "Un rasage et un nouveau look, dans mon fauteuil."),
 "general_store": ("Shopkeeper", "Commerçante", "Bottles, ingredients, furniture. Order and I deliver by train.", "Bouteilles, ingrédients, meubles. Commandez, je livre par le train."),
 "post_office": ("Postal clerk", "Employé de poste", "Letters, orders and contracts pass through my window.", "Lettres, commandes et contrats passent par mon guichet."),
 "undertaker": ("Undertaker", "Croque-mort", "Business is slow. People here are surprisingly stubborn.", "Les affaires sont calmes. Les gens d'ici sont obstinés."),
 "hotel": ("Hotelier", "Hôtelière", "Rooms are clean. Travelers who rest here end up in your saloon.", "Les chambres sont propres. Les voyageurs qui y dorment finissent dans votre saloon."),
 "station": ("Station clerk", "Employé de gare", "Trains at 8:30, 12:00, 15:30, 18:00 and 21:30. Check the board.", "Trains à 8 h 30, 12 h, 15 h 30, 18 h et 21 h 30. Voyez le tableau."),
 "stable": ("Stable keeper", "Palefrenier", "Horses eat more than the whole town drinks.", "Les chevaux mangent plus que toute la ville ne boit."),
 "church": ("Reverend", "Révérend", "Come as you are. The pews are free, the sermons are not short.", "Venez comme vous êtes. Les bancs sont libres, les sermons pas courts."),
 "offices": ("Lawyer", "Avocat", "Contracts and disputes. Everything has a price in writing.", "Contrats et litiges. Tout a un prix, par écrit."),
 "": ("Resident", "Habitant", "I get around town. Ask the shops, they know more than me.", "Je traîne en ville. Demandez aux commerçants, ils en savent plus que moi."),
}
for k, (jen, jfr, hen, hfr) in JOBS.items():
    add("JOB_" + (k.upper() or "NONE"), jen, jfr)
    add("HINT_" + (k.upper() or "NONE"), hen, hfr)

LINES = {
 "amos": [("Keep it peaceful in that saloon of yours and we'll get along.", "Gardez votre saloon paisible et nous nous entendrons."), ("I wrote the town rules myself. Two pages.", "J'ai écrit moi-même le règlement. Deux pages."), ("Ever shot a tin can off a fence? Me neither. Don't tell anyone.", "Déjà tiré sur une boîte de conserve ? Moi non plus. Chut.")],
 "ezra": [("Interest is the only honest income.", "L'intérêt est le seul revenu honnête."), ("A loan today builds a tavern tomorrow.", "Un prêt aujourd'hui construit une taverne demain."), ("I do not drink. I merely audit the bottles.", "Je ne bois pas. J'audite simplement les bouteilles.")],
 "silas": [("You have the face of a man who needs a trim.", "Vous avez la tête de quelqu'un qui a besoin d'une coupe."), ("I hear every secret in this town. Hot towels loosen tongues.", "J'entends tous les secrets de la ville. Les serviettes chaudes délient les langues."), ("Mustache wax. Never leave town without it.", "De la cire à moustache. Ne quittez jamais la ville sans.")],
 "hattie": [("Whatever you need, I have it or I can order it.", "Ce qu'il vous faut, je l'ai ou je le commande."), ("The new bottles came in. Pretty as a picture.", "Les nouvelles bouteilles sont arrivées. Jolies comme tout."), ("Pay on the nose and I'll throw in a lollipop.", "Payez comptant et j'ajoute une sucette.")],
 "wendell": [("Every letter in this town passes my hands. I read none. Mostly.", "Chaque lettre de la ville passe entre mes mains. Je n'en lis aucune. Presque."), ("Your order will come on the next train.", "Votre commande arrivera par le prochain train."), ("A contract signed is a contract kept.", "Contrat signé, contrat tenu.")],
 "cornelius": [("Cheerful business, mine. Always a customer in the end.", "Un métier joyeux. Il y a toujours un client à la fin."), ("Keep brawls out of your saloon. I hate extra work.", "Pas de bagarres dans votre saloon. Je déteste le travail en plus."), ("A nice golden dust, if you please.", "Un beau Golden Dust, je vous prie.")],
 "mabel": [("Travelers sleep here, then wander into your saloon. Good for both of us.", "Les voyageurs dorment ici, puis vont dans votre saloon. Bon pour nous deux."), ("Fresh sheets every morning.", "Des draps frais chaque matin."), ("Rosalie plays the piano if you ask nicely.", "Rosalie joue du piano si on le lui demande poliment.")],
 "jasper": [("The 21:30 is always late. The others, never.", "Le train de 21 h 30 est toujours en retard. Les autres, jamais."), ("Crates arrive on the goods car. Orders ride with them.", "Les caisses arrivent dans le wagon de marchandises, avec les commandes."), ("Mind the platform edge.", "Attention au bord du quai.")],
 "tobias": [("Horses know who is kind. Be kind.", "Les chevaux savent qui est gentil. Soyez gentil."), ("Hay prices, I tell you.", "Les prix du foin, je vous jure."), ("A cold sarsaparilla after the evening feed. Heaven.", "Une salsepareille fraîche après le repas du soir. Le paradis.")],
 "ambrose": [("All are welcome. Even saloon keepers.", "Tous sont les bienvenus. Même les patrons de saloon."), ("I pray for rain and for fewer brawls.", "Je prie pour la pluie et pour moins de bagarres."), ("A Cactus Fizz is not a sin. Two perhaps.", "Un Cactus Fizz n'est pas un péché. Deux, peut-être.")],
 "lucas": [("Contracts are won in the saloon, not the office.", "Les contrats se gagnent au saloon, pas au bureau."), ("I represent half the town and sue the other half.", "Je représente la moitié de la ville et je poursuis l'autre."), ("Golden Dust, on the house. Billing me later.", "Un Golden Dust, offert. Facturez-moi plus tard.")],
 "rosalie": [("I play for tips and for the sheer joy of it.", "Je joue pour les pourboires et pour le plaisir."), ("Your piano is out of tune. I love it anyway.", "Votre piano est désaccordé. Je l'adore quand même."), ("A little music and the whole room drinks more.", "Un peu de musique et toute la salle boit plus.")],
 "gus": [("Forty years in the mine and not one nugget. Not one.", "Quarante ans à la mine et pas une pépite. Pas une."), ("The hills sing at night. Don't laugh.", "Les collines chantent la nuit. Ne riez pas."), ("Sarsaparilla keeps the dust out of my chest.", "La salsepareille garde la poussière hors de ma poitrine.")],
 "clem": [("Crops are thirsty. So am I.", "Les cultures ont soif. Moi aussi."), ("Nice saloon you've got. Smells of progress.", "Joli saloon. Ça sent le progrès."), ("My cow is smarter than my brother.", "Ma vache est plus maligne que mon frère.")],
 "billy": [("I ride, I drink, I ride again.", "Je chevauche, je bois, je rechevauche."), ("Cactus Fizz tastes like victory.", "Le Cactus Fizz a un goût de victoire."), ("Bet you can't hit the dartboard from the bar.", "Je parie que vous ne touchez pas la cible depuis le bar.")],
 "nora": [("I know everybody's business. Ask me anything.", "Je connais les affaires de tout le monde. Demandez-moi."), ("The barber talks too much, but his towels are lovely.", "Le barbier parle trop, mais ses serviettes sont délicieuses."), ("Lemonade, if you have it. I do not drink the strong stuff.", "De la limonade si vous en avez. Je ne bois pas de fort.")],
 "pip": [("I'm not lost. I'm exploring.", "Je ne suis pas perdu. J'explore."), ("Is it true the train carries gold?", "Il paraît que le train transporte de l'or ?"), ("I want to be a sheriff. Or a baker.", "Je veux être shérif. Ou boulanger.")],
}
for rid, lines in LINES.items():
    for i, (en, fr) in enumerate(lines, 1):
        add("DLG_%s_%d" % (rid.upper(), i), en, fr)

def main():
    p = "localization/strings.csv"
    existing = list(csv.reader(open(p, encoding="utf-8", newline="")))
    have = {r[0] for r in existing if r}
    out = io.StringIO()
    w = csv.writer(out, lineterminator="\n")
    n = 0
    for k, (en, fr) in ROWS.items():
        if k not in have:
            w.writerow([k, en, fr]); n += 1
    data = open(p, encoding="utf-8", newline="").read()
    if data and not data.endswith("\n"): data += "\n"
    open(p, "w", encoding="utf-8", newline="").write(data + out.getvalue())
    print("added", n, "strings")
main()
