#!/usr/bin/env python3
"""
Build/augment the DiscoverCanadaPrep question bank.

- CURATED_EXTRA  : hand-authored questions (incl. time-sensitive "current facts"),
                   authoritative — they overwrite same-id rows already in the file.
- build_generated: deterministic, fact-driven questions (capitals, dates, facts).
- Questions whose id starts with "gen-" are treated as generated and rebuilt
  each run; everything else in the file is preserved as curated.

The app shuffles options at runtime, so generated/curated-extra questions list
the correct answer first (correctIndex 0).

Run:  python3 tools/build_questions.py
"""

import json, os, sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
JSON_PATH = os.path.join(ROOT, "DiscoverCanadaPrep", "DiscoverCanadaPrep", "Resources", "questions.json")

VERIFY = " Current office-holders can change — verify the latest near your test date (the app refreshes these automatically)."

CAPITALS = [
    ("Ontario", "Toronto"), ("Quebec", "Québec City"), ("Nova Scotia", "Halifax"),
    ("New Brunswick", "Fredericton"), ("Manitoba", "Winnipeg"), ("British Columbia", "Victoria"),
    ("Prince Edward Island", "Charlottetown"), ("Saskatchewan", "Regina"), ("Alberta", "Edmonton"),
    ("Newfoundland and Labrador", "St. John's"), ("Northwest Territories", "Yellowknife"),
    ("Yukon", "Whitehorse"), ("Nunavut", "Iqaluit"),
]
ALL_CAPS = [c for _, c in CAPITALS]
ALL_PROV = [p for p, _ in CAPITALS]

CHAPTER_NAMES = {
    "rightsResponsibilities": "Rights & Responsibilities",
    "whoWeAre": "Who We Are",
    "history": "Canada's History",
    "modernCanada": "Modern Canada",
    "government": "How Canadians Govern Themselves",
    "elections": "Federal Elections",
    "justice": "The Justice System",
    "symbols": "Canadian Symbols",
    "economyRegions": "Economy & Regions",
}

# City-focused follow-up notes for each capital. Phrasing drives the note label
# in-app: "Don't confuse" / "Keep in mind" / "Good to know".
CAP_CONTEXT = {
    "Ontario": "Toronto is Canada's largest city and its financial centre. Keep in mind: the capital of Canada is Ottawa (also in Ontario) — a very common mix-up.",
    "Quebec": "Québec City, founded by Champlain in 1608, is one of the oldest cities in North America and the only fortified (walled) city north of Mexico. Montréal is Quebec's largest city.",
    "Nova Scotia": "Halifax is Canada's largest east-coast port — deep-water and ice-free — and home to Canada's largest naval base.",
    "New Brunswick": "Fredericton is the capital of New Brunswick, Canada's only officially bilingual province. Don't confuse Saint John, NB (its largest city) with St. John's, NL.",
    "Manitoba": "Winnipeg, at the famous Portage and Main intersection, is a major transport hub; its St. Boniface district is one of Western Canada's largest French-speaking communities.",
    "British Columbia": "Victoria, on Vancouver Island, is named after Queen Victoria. Don't confuse it with Vancouver — BC's largest city and busiest port, which is on the mainland.",
    "Prince Edward Island": "Charlottetown is the 'Birthplace of Confederation' — it hosted the 1864 conference — and is the capital of PEI, Canada's smallest province.",
    "Saskatchewan": "Regina (Latin for 'queen') is home to the RCMP training academy; Saskatchewan is the 'breadbasket of the world' and rich in potash and uranium.",
    "Alberta": "Edmonton is Alberta's capital and a gateway to the northern oil sands. Don't confuse Edmonton (the capital) with Calgary, Alberta's largest city.",
    "Newfoundland and Labrador": "St. John's is the most easterly city in North America, one of the continent's oldest, and keeps its own half-hour time zone. Don't confuse St. John's, NL with Saint John, NB.",
    "Northwest Territories": "Yellowknife, the 'diamond capital of North America', sits on Great Slave Lake. Keep in mind the three northern capitals: Whitehorse (Yukon), Yellowknife (NWT), Iqaluit (Nunavut).",
    "Yukon": "Whitehorse, Yukon's capital, grew from the 1890s Klondike Gold Rush; Mount Logan, Canada's highest mountain, is in Yukon. Keep in mind the three northern capitals: Whitehorse (Yukon), Yellowknife (NWT), Iqaluit (Nunavut).",
    "Nunavut": "Iqaluit (formerly Frobisher Bay) is the capital of Nunavut, created in 1999; about 85% of its people are Inuit. Keep in mind the three northern capitals: Whitehorse (Yukon), Yellowknife (NWT), Iqaluit (Nunavut).",
}

# Extra "Good to know" context for the hand-authored curated questions (by id).
CURATED_CONTEXT = {
    "rights-fundamental-freedoms-001": "The four fundamental freedoms: (1) conscience & religion; (2) thought, belief, opinion & expression (incl. the press); (3) peaceful assembly; (4) association. 'Equality rights' and 'mobility rights' are separate Charter rights — not fundamental freedoms.",
    "rights-responsibilities-001": "Responsibilities of citizenship: obey the law; take care of yourself and your family; serve on a jury; vote; help others in the community; and protect Canada's heritage and environment. (Rights are different from responsibilities.)",
    "whoweare-founding-peoples-001": "Canada's three founding peoples are Aboriginal, French and British. The three Aboriginal groups are First Nations, Inuit and Métis.",
    "whoweare-inuit-001": "'Inuit' means 'the people' in Inuktitut; they live mainly in the Arctic. Don't confuse them with the Métis (mixed ancestry, mostly the Prairies) or First Nations.",
    "history-name-canada-001": "Jacques Cartier (1530s) heard the Iroquoian word 'kanata' (village). Don't confuse Cartier (named Canada) with John Cabot (first mapped the East Coast, 1497).",
    "history-plains-abraham-001": "In 1759 the British defeated the French; both commanders — Wolfe (British) and Montcalm (French) — died. It ended France's empire in America.",
    "history-confederation-001": "Confederation: July 1, 1867 (British North America Act). First PM: Sir John A. Macdonald. The original four provinces were Ontario, Quebec, Nova Scotia and New Brunswick.",
    "modern-quiet-revolution-001": "The Quiet Revolution (1960s) rapidly modernized Quebec and fuelled the sovereignty movement (Quebec referendums in 1980 and 1995, both defeated).",
    "gov-parliament-parts-001": "Parliament = the Sovereign (King) + the Senate + the House of Commons. Don't confuse the three PARTS of Parliament with the three BRANCHES of government (executive, legislative, judicial).",
    "gov-constitutional-monarchy-001": "Head of State = the King, represented by the Governor General. Head of Government = the Prime Minister. Canada is also a parliamentary democracy and a federal state.",
    "elections-who-can-vote-001": "To vote you must be (1) a Canadian citizen, (2) at least 18 on election day, and (3) on the voters' list. Voting is a responsibility, but it is not compulsory.",
    "elections-secret-ballot-001": "The ballot is secret — no one (not family, employer or union) may require you to reveal your vote. You mark an X beside your chosen candidate.",
    "justice-supreme-court-001": "The Supreme Court of Canada is the final court of appeal; the Federal Court handles matters involving the federal government. Canadian justice rests on the presumption of innocence.",
    "symbols-anthem-001": "'O Canada' became the national anthem in 1980 (first sung 1880). The ROYAL anthem is 'God Save the King' — don't confuse the two. The English and French versions of O Canada have different words.",
    "symbols-victoria-cross-001": "The Victoria Cross is the highest military honour (for bravery in the presence of the enemy). The Order of Canada (1967) is the broader civilian honours system.",
    "economy-trading-partner-001": "The U.S. is Canada's largest trading partner — over three-quarters of exports go there — and the two share the world's longest undefended border.",
    "economy-capital-canada-001": "Ottawa (on the Ottawa River) is Canada's capital, chosen by Queen Victoria in 1857. Don't confuse it with Toronto (Ontario's capital) or Montreal.",
    "economy-capital-on-001": "Toronto is the capital of Ontario AND Canada's largest city — but the capital of Canada is Ottawa. This is a classic mix-up.",
    "history-vimy-001": "At Vimy Ridge (April 9, 1917) the Canadian Corps won a defining First World War victory, marked as Vimy Day. Canada's WWI commander was Sir Arthur Currie.",
    "gen-fact2-03": "Don't confuse: a bill is a proposed law; it becomes law only after both chambers pass it and the Governor General grants Royal Assent.",
    "gen-fact2-04": "The Prime Minister selects Cabinet ministers, usually from among elected MPs; together they run the government departments.",
    "gen-fact2-05": "An MP represents everyone in their riding — not only the people who voted for them.",
    "gen-fact2-06": "Keep in mind: 'riding', 'constituency' and 'electoral district' all mean the same thing.",
    "gen-fact2-08": "Federal areas include national defence, foreign policy, currency, criminal law and citizenship.",
    "gen-fact2-10": "The police are there to help; almost all forces have a process to raise concerns about their service or conduct.",
    "gen-fact2-12": "The Charter (1982) is part of the Constitution; Magna Carta (1215) is the historic 'Great Charter of Freedoms'.",
    "gen-fact2-14": "Canada does not tolerate so-called 'barbaric cultural practices' such as spousal abuse or forced marriage.",
    "gen-fact2-15": "Habeas corpus comes from English common law — the right to challenge unlawful detention.",
    "gen-fact2-19": "Keep in mind the Prairie capitals: Winnipeg (Manitoba), Regina (Saskatchewan), Edmonton (Alberta).",
    "gen-fact2-20": "Keep in mind the Atlantic capitals: St. John's (NL), Charlottetown (PEI), Halifax (NS), Fredericton (NB).",
    "gen-fact2-21": "The five Great Lakes: Superior (largest freshwater lake in the world), Huron, Michigan (in the U.S.), Erie and Ontario.",
    "gen-fact2-25": "Don't confuse Canada Day (July 1) with Quebec's Fête nationale (June 24).",
    "gen-fact2-28": "Keep in mind: the English and French versions of O Canada have different words.",
    "gen-fact2-32": "Quebec's abundant fresh water makes it Canada's largest producer of hydro-electricity.",
    "gen-fact2-36": "Voyageurs and coureurs des bois drove the fur trade and formed strong alliances with First Nations.",
}

# prompt, correct year, [distractors], category, pdfPage, context
DATES = [
    ("In what year was Confederation (the Dominion of Canada created)?", "1867", ["1864", "1871", "1812"],
     "history", 18, "On July 1, 1867 the British North America Act united Ontario, Quebec, Nova Scotia and New Brunswick into the Dominion of Canada. July 1 is celebrated as Canada Day."),
    ("In what year did the War of 1812 begin?", "1812", ["1759", "1867", "1814"],
     "history", 16, "The United States invaded Canada in 1812 but was defeated, helping ensure Canada would remain independent of the U.S. Laura Secord and Sir Isaac Brock are famous figures from this war."),
    ("When did the Canadian Charter of Rights and Freedoms become part of the Constitution?", "1982", ["1867", "1931", "1960"],
     "rightsResponsibilities", 8, "In 1982 the Constitution was 'patriated' and the Charter was added, guaranteeing fundamental freedoms and rights to all Canadians."),
    ("In what year was the Battle of Vimy Ridge?", "1917", ["1944", "1899", "1812"],
     "history", 20, "At Vimy Ridge (April 9, 1917) the Canadian Corps won a defining First World War victory. April 9 is marked as Vimy Day."),
    ("In what year did Nunavut become a territory?", "1999", ["1949", "1905", "1982"],
     "history", 19, "Nunavut ('our land' in Inuktitut) was created in 1999 from the eastern Northwest Territories; about 85% of its people are Inuit."),
    ("In what year did Newfoundland and Labrador join Canada?", "1949", ["1867", "1905", "1999"],
     "history", 19, "Newfoundland and Labrador was the last province to join Confederation, in 1949."),
    ("In what year was the last spike of the Canadian Pacific Railway driven?", "1885", ["1867", "1905", "1914"],
     "history", 20, "The CPR was completed in 1885 (last spike driven by Donald Smith), a symbol of national unity linking Canada from sea to sea. Chinese labourers played a major role."),
    ("In what year did the Battle of the Plains of Abraham take place?", "1759", ["1812", "1867", "1604"],
     "history", 15, "In 1759 the British defeated the French at Québec City, ending France's empire in America. Both commanders, Wolfe and Montcalm, died."),
    ("Which Act first granted elected assemblies and split Quebec into Upper and Lower Canada?", "The Constitutional Act of 1791", ["The Constitutional Act of 1867", "The Quebec Act of 1774", "The Constitution Act of 1982"],
     "history", 17, "The Constitutional Act of 1791 created Upper Canada (now Ontario) and Lower Canada (now Quebec) and gave them their first elected legislative assemblies."),
    ("Which province was the first to give women the right to vote (1916)?", "Manitoba", ["Quebec", "Ontario", "Nova Scotia"],
     "history", 21, "Manitoba was first to grant women the provincial vote, in 1916. Women won the federal vote in 1917–1918; Agnes Macphail became the first female MP in 1921."),
]

# prompt, correct, [distractors], category, page, [tags], difficulty, context(optional)
FACTS = [
    ("How many provinces and territories does Canada have?", "10 provinces and 3 territories",
     ["13 provinces and 3 territories", "10 provinces and 5 territories", "12 provinces and 1 territory"],
     "economyRegions", 44, ["geography"], "easy", "Canada has 10 provinces and 3 territories. Each has its own capital city."),
    ("What are the two official languages of Canada?", "English and French",
     ["English and Inuktitut", "French and Inuktitut", "English and Indigenous languages"],
     "whoWeAre", 10, ["languages"], "easy", "English and French are Canada's official languages; federal services are offered in both."),
    ("Which is the only officially bilingual province?", "New Brunswick",
     ["Quebec", "Ontario", "Manitoba"], "economyRegions", 47, ["languages"], "medium",
     "New Brunswick is Canada's only officially bilingual province; about one-third of its people live and work in French."),
    ("What are the three main groups of Aboriginal peoples?", "First Nations, Inuit and Métis",
     ["Acadians, Métis and Inuit", "First Nations, Acadians and Inuit", "Inuit, Métis and Loyalists"],
     "whoWeAre", 10, ["aboriginal"], "easy", "About 65% are First Nations, 30% Métis and 4% Inuit. 'Inuit' means 'the people'; the Métis are of mixed ancestry and speak Michif."),
    ("Who are the Métis?", "A distinct people of mixed Aboriginal and European ancestry, most living in the Prairies",
     ["The Aboriginal people of the Arctic", "French-speaking Catholics in Ontario", "Descendants of the United Empire Loyalists"],
     "whoWeAre", 10, ["aboriginal"], "medium", "The Métis speak Michif and live mostly in the Prairie provinces. Louis Riel, the 'Father of Manitoba', was a Métis leader."),
    ("Who are the Acadians?", "Descendants of French colonists who began settling the Maritimes in 1604",
     ["Aboriginal people of the Arctic", "English-speaking Loyalists", "Settlers of British Columbia"],
     "whoWeAre", 11, ["acadians"], "medium", "Between 1755–1763 more than two-thirds of the Acadians were deported in the 'Great Upheaval', yet Acadian culture survives today."),
    ("What is Canada's national winter sport?", "Ice hockey",
     ["Lacrosse", "Curling", "Skiing"], "symbols", 38, ["sports"], "easy",
     "Ice hockey is the national winter sport and most popular spectator sport; lacrosse is the national summer sport."),
    ("What is Canada's national summer sport?", "Lacrosse",
     ["Ice hockey", "Soccer", "Baseball"], "symbols", 38, ["sports"], "medium",
     "Lacrosse, first played by Aboriginal peoples, is the national summer sport. Soccer has the most registered players."),
    ("On which coin does the beaver appear?", "The five-cent coin",
     ["The 25-cent coin", "The one-dollar coin", "The ten-cent coin"], "symbols", 38, ["symbols"], "medium",
     "The industrious beaver — an early symbol of the fur trade and the Hudson's Bay Company — appears on the nickel (5-cent coin)."),
    ("What does Canada's motto “A Mari Usque Ad Mare” mean?", "From sea to sea",
     ["From the river to the sea", "From sea to the ends of the earth", "Strong and free"],
     "symbols", 38, ["motto"], "medium", "The Latin motto 'A Mari Usque Ad Mare' means 'from sea to sea', reflecting Canada's span across the continent."),
    ("Until what age may a Senator serve?", "Age 75",
     ["Age 65", "Age 70", "There is no age limit"], "government", 28, ["senate"], "medium",
     "Senators are appointed by the Governor General on the advice of the Prime Minister and may serve until age 75."),
    ("How are Senators chosen?", "Appointed by the Governor General on the advice of the Prime Minister",
     ["Elected by Canadian citizens", "Appointed by the King", "Chosen by the provincial premiers"],
     "government", 28, ["senate"], "medium", "Unlike MPs (who are elected), Senators are appointed and review/revise bills as the 'chamber of sober second thought'."),
    ("Who is the Sovereign's representative in the provinces?", "The Lieutenant Governor",
     ["The Premier", "The Governor General", "A Senator"], "government", 28, ["monarchy"], "medium",
     "The Lieutenant Governor represents the King in each province; the Governor General represents him federally; a Commissioner represents the federal government in each territory."),
    ("Who is the Head of Government of Canada?", "The Prime Minister",
     ["The King", "The Governor General", "The Chief Justice"], "government", 28, ["government"], "easy",
     "The Prime Minister is the Head of Government and directs the running of the country. The King is the Head of State."),
    ("What are the three levels of government in Canada?", "Federal, provincial/territorial, and municipal",
     ["Federal, state, and local", "Federal, provincial, and city", "National, regional, and town"],
     "government", 28, ["government"], "easy", "Federal handles national matters; provincial/territorial handle education and health; municipal governments handle local services."),
    ("What do you mark on a federal election ballot?", "An X",
     ["Your name", "The candidate's number", "A checkmark and your signature"], "elections", 30, ["voting"], "easy",
     "You mark an X beside your chosen candidate, fold the ballot, and the ballot is secret — no one may see how you voted."),
    ("What is a majority government?", "When the party in power holds at least half the seats in the House of Commons",
     ["When the party in power holds about one third of the seats", "When two parties share power equally", "When the Senate holds most seats"],
     "elections", 30, ["government"], "medium", "A minority government holds fewer than half the seats and must rely on support from other parties to pass legislation."),
    ("Which party becomes the Official Opposition?", "The party with the second-most seats in the House of Commons",
     ["The party chosen by the Prime Minister", "The party with the fewest votes", "Any independent candidate"],
     "elections", 31, ["opposition"], "medium", "The Official Opposition (also called His Majesty's Loyal Opposition) holds the government to account and proposes improvements."),
    ("What does “presumption of innocence” mean?", "Everyone is considered innocent until proven guilty",
     ["Guilt is decided by public opinion", "Everyone is guilty until proven innocent", "Only judges may decide guilt"],
     "justice", 36, ["justice"], "easy", "A cornerstone of Canadian justice: the burden is on the state to prove guilt; the accused is presumed innocent."),
    ("Who was Canada's first Prime Minister?", "Sir John A. Macdonald",
     ["Sir Wilfrid Laurier", "Louis Riel", "Sir George-Étienne Cartier"], "history", 18, ["firsts"], "easy",
     "Sir John A. Macdonald, a Father of Confederation, became the first PM in 1867. His portrait is on the $10 bill; January 11 is Sir John A. Macdonald Day."),
    ("Who was the first French-Canadian Prime Minister?", "Sir Wilfrid Laurier",
     ["Sir John A. Macdonald", "Sir George-Étienne Cartier", "Louis Riel"], "history", 21, ["firsts"], "medium",
     "Sir Wilfrid Laurier was the first French-Canadian PM; his portrait is on the $5 bill."),
    ("Who is considered the “Father of Manitoba”?", "Louis Riel",
     ["Sir John A. Macdonald", "Sir Sam Steele", "Sir Wilfrid Laurier"], "history", 19, ["firsts"], "medium",
     "Louis Riel led the Métis and the Red River resistance, bringing Manitoba into Confederation in 1870. He was later executed for high treason."),
    ("What did the Canadian Pacific Railway symbolize?", "National unity",
     ["Industrial wealth", "Easy access to the West Coast", "Foreign investment"], "history", 20, ["cpr"], "medium",
     "Completed in 1885, the CPR linked Canada from sea to sea and fulfilled the promise that brought British Columbia into Confederation."),
    ("What is the significance of the discovery of insulin by Banting and Best?", "It treats diabetes and has saved millions of lives worldwide",
     ["It cured cancer", "It made Canada wealthy", "It allowed people to eat anything"], "history", 26, ["inventions"], "medium",
     "Sir Frederick Banting and Charles Best, in Toronto, discovered insulin — a hormone that treats diabetes and has saved millions of lives."),
    ("Three oceans border Canada. Which are they?", "Pacific, Atlantic and Arctic",
     ["Pacific, Atlantic and Indian", "Atlantic, Arctic and Hudson", "Pacific, Arctic and Bering"],
     "economyRegions", 44, ["geography"], "easy", "Canada — the world's second-largest country — is bordered by the Pacific (west), Atlantic (east) and Arctic (north) oceans."),
    ("Where does Canada rank among the world's largest countries by area?", "Second largest",
     ["Largest", "Third largest", "Fifth largest"], "economyRegions", 44, ["geography"], "easy",
     "Canada is the second-largest country in the world by area (after Russia), covering about 10 million square kilometres."),
    ("In which region do more than half of Canadians live?", "Central Canada",
     ["The Prairies", "Atlantic Canada", "The North"], "economyRegions", 47, ["geography"], "medium",
     "More than half of Canadians live in Central Canada (Ontario and Quebec) — the country's industrial and manufacturing heartland."),
    ("Which region covers more than one-third of Canada's land area?", "The Northern territories",
     ["Central Canada", "The Prairies", "Atlantic Canada"], "economyRegions", 50, ["geography"], "medium",
     "The three territories cover about one-third of Canada's land but have only ~100,000 people. The North is the 'Land of the Midnight Sun'."),
    ("Which province is the main producer of pulp and paper and hydro-electricity?", "Quebec",
     ["Ontario", "British Columbia", "Manitoba"], "economyRegions", 47, ["geography"], "medium",
     "Quebec, drawing on the Canadian Shield and abundant fresh water, is Canada's largest producer of hydro-electricity and pulp and paper."),
    ("What was the “Underground Railroad”?", "An anti-slavery network that helped thousands of slaves escape the U.S. and settle in Canada",
     ["A railway through the Rocky Mountains", "Canada's first subway", "A fur-trade route to the U.S."],
     "history", 16, ["slavery"], "medium", "Slavery was abolished across the British Empire in 1833. Thousands of enslaved people escaped to Canada via the Underground Railroad."),
    ("What is the largest religious affiliation in Canada?", "Catholic",
     ["Muslim", "Jewish", "Hindu"], "whoWeAre", 12, ["religion"], "medium",
     "Most Canadians identify as Christian, with Catholic the largest single affiliation, followed by various Protestant churches."),
    ("Which animal is an official symbol of Canada?", "The beaver",
     ["The moose", "The deer", "The polar bear"], "symbols", 38, ["symbols"], "easy",
     "The beaver, tied to the historic fur trade, is an official emblem of Canada and appears on the 5-cent coin."),
    ("Which country borders Canada to the south?", "The United States",
     ["Mexico", "Greenland", "Russia"], "economyRegions", 42, ["geography"], "easy",
     "The U.S. is Canada's neighbour to the south and its largest trading partner; they share the world's longest undefended border."),
    ("Where do most French-speaking Canadians live?", "Quebec",
     ["Ontario", "New Brunswick", "Manitoba"], "whoWeAre", 10, ["languages"], "easy",
     "Most Francophones live in Quebec, though about one million live in Ontario, New Brunswick and Manitoba."),
    ("Which province is the smallest in land area?", "Prince Edward Island",
     ["Nova Scotia", "New Brunswick", "Newfoundland and Labrador"], "economyRegions", 46, ["geography"], "medium",
     "Prince Edward Island is the smallest province and the 'birthplace of Confederation' (the 1864 Charlottetown Conference)."),
    ("Which province has its own (half-hour) time zone?", "Newfoundland and Labrador",
     ["Nova Scotia", "British Columbia", "Manitoba"], "economyRegions", 46, ["geography"], "medium",
     "Newfoundland and Labrador — the most easterly point in North America — keeps its own half-hour time zone."),
    ("What will you promise when you take the Oath of Citizenship?", "To be faithful to the Sovereign, observe Canada's laws, and fulfil the duties of a citizen",
     ["To be faithful only to the flag", "To serve in the military", "To pay taxes only"],
     "rightsResponsibilities", 6, ["oath"], "medium", "The Oath pledges allegiance to the Sovereign (who personifies Canada), to obey its laws including the Constitution, and to fulfil a citizen's duties."),
    ("Which port is the largest and busiest in Canada?", "The Port of Vancouver",
     ["The Port of Halifax", "The Port of Montreal", "The Port of Toronto"], "economyRegions", 49, ["geography"], "medium",
     "The Port of Vancouver is Canada's largest and busiest, and the country's gateway to the Asia-Pacific."),
    ("Who were the United Empire Loyalists?", "Settlers loyal to the Crown who fled the American Revolution to settle in Canada",
     ["Aboriginal peoples", "French fur traders", "Members of the Métis nation"], "history", 15, ["loyalists"], "medium",
     "About 40,000 Loyalists fled north after 1776, settling in Nova Scotia and Quebec and shaping English-speaking Canada."),
    ("What is the highest court in Canada?", "The Supreme Court of Canada",
     ["The Federal Court", "The Court of King's Bench", "A provincial court"], "justice", 36, ["courts"], "easy",
     "The Supreme Court of Canada is the final court of appeal; the Federal Court deals with matters concerning the federal government."),
    ("What is the highest military honour a Canadian can receive?", "The Victoria Cross",
     ["The Order of Canada", "The Order of Merit", "The Cross of Valour"], "symbols", 40, ["honours"], "medium",
     "The Victoria Cross is awarded for the most conspicuous bravery in the presence of the enemy; the Order of Canada is the broader honours system (est. 1967)."),
    ("Roughly what is Canada's population today?", "About 41 million",
     ["About 25 million", "About 60 million", "About 100 million"], "economyRegions", 44, ["current-facts"], "medium",
     "Canada's population is about 41 million and growing." + VERIFY),
]

# Hand-authored, authoritative (overwrite same-id rows). Includes time-sensitive facts.
CURATED_EXTRA = [
    # --- Time-sensitive / current facts (kept fresh via remote update) ---
    {"id": "current-monarch-001", "category": "government", "type": "multipleChoice", "isTimeSensitive": True,
     "prompt": "Who is Canada's Head of State?",
     "correct": "King Charles III", "distractors": ["The Prime Minister", "The Governor General", "The Chief Justice"],
     "explanation": "Canada's Head of State is the Sovereign — King Charles III — represented in Canada by the Governor General.",
     "context": "Canada is a constitutional monarchy. The King is a symbol of sovereignty and a guardian of constitutional freedoms; he does not run the government — the Prime Minister does." + VERIFY,
     "page": 28, "tags": ["monarch", "current-facts"]},
    {"id": "current-pm-001", "category": "government", "type": "multipleChoice", "isTimeSensitive": True,
     "prompt": "Who is the current Prime Minister of Canada?",
     "correct": "Mark Carney", "distractors": ["Justin Trudeau", "Pierre Poilievre", "Doug Ford"],
     "explanation": "Mark Carney (Liberal Party) is the Prime Minister and Head of Government.",
     "context": "The Prime Minister is the leader of the party with the most seats in the House of Commons and directs the governing of the country." + VERIFY,
     "page": 28, "tags": ["pm", "current-facts"]},
    {"id": "current-gg-001", "category": "government", "type": "multipleChoice", "isTimeSensitive": True,
     "prompt": "Who is the Governor General of Canada?",
     "correct": "Louise Arbour", "distractors": ["Mary Simon", "David Johnston", "Julie Payette"],
     "explanation": "The Governor General represents the King (the Sovereign) in Canada.",
     "context": "The Governor General is appointed by the Sovereign on the advice of the Prime Minister, usually for about five years, and carries out the Crown's constitutional and ceremonial duties." + VERIFY,
     "page": 28, "tags": ["gg", "current-facts"]},
    {"id": "current-ruling-party-001", "category": "elections", "type": "multipleChoice", "isTimeSensitive": True,
     "prompt": "Which political party is currently in power federally?",
     "correct": "Liberal Party", "distractors": ["Conservative Party", "New Democratic Party", "Bloc Québécois"],
     "explanation": "The Liberal Party currently forms the federal government.",
     "context": "After a federal election, the party with the most seats in the House of Commons is invited by the Governor General to form the government." + VERIFY,
     "page": 31, "tags": ["party", "current-facts"]},
    {"id": "current-opposition-001", "category": "elections", "type": "multipleChoice", "isTimeSensitive": True,
     "prompt": "Which party is the Official Opposition in the House of Commons?",
     "correct": "Conservative Party", "distractors": ["New Democratic Party", "Liberal Party", "Green Party"],
     "explanation": "The Conservative Party is currently the Official Opposition.",
     "context": "The Official Opposition — also called His Majesty's Loyal Opposition — is the party with the second-most seats; its role is to hold the government to account." + VERIFY,
     "page": 31, "tags": ["opposition", "current-facts"]},
    {"id": "on-premier-001", "category": "government", "type": "multipleChoice", "isTimeSensitive": True, "province": "on",
     "prompt": "Who is the Premier of Ontario?",
     "correct": "Doug Ford", "distractors": ["Kathleen Wynne", "Marit Stiles", "Olivia Chow"],
     "explanation": "Doug Ford (Progressive Conservative) is the Premier of Ontario.",
     "context": "A Premier is the head of government of a province — the provincial equivalent of the Prime Minister." + VERIFY,
     "page": 28, "tags": ["premier", "ontario", "current-facts"]},
    {"id": "on-lg-001", "category": "government", "type": "multipleChoice", "isTimeSensitive": True, "province": "on",
     "prompt": "Who is the Lieutenant Governor of Ontario?",
     "correct": "Edith Dumont", "distractors": ["Elizabeth Dowdeswell", "David Onley", "James Bartleman"],
     "explanation": "The Lieutenant Governor represents the King (the Sovereign) in Ontario.",
     "context": "Each province has a Lieutenant Governor who carries out the Crown's role provincially, just as the Governor General does federally." + VERIFY,
     "page": 28, "tags": ["lieutenant-governor", "ontario", "current-facts"]},
    {"id": "on-opposition-leader-001", "category": "elections", "type": "multipleChoice", "isTimeSensitive": True, "province": "on",
     "prompt": "Who is the Leader of the Opposition in Ontario?",
     "correct": "Marit Stiles", "distractors": ["Bonnie Crombie", "Doug Ford", "Andrea Horwath"],
     "explanation": "Marit Stiles leads the Ontario NDP, the Official Opposition at Queen's Park.",
     "context": "The provincial Opposition holds the governing party to account in the provincial legislature." + VERIFY,
     "page": 34, "tags": ["opposition", "ontario", "current-facts"]},
    {"id": "on-mayor-toronto-001", "category": "government", "type": "multipleChoice", "isTimeSensitive": True, "province": "on",
     "prompt": "Who is the Mayor of Toronto?",
     "correct": "Olivia Chow", "distractors": ["John Tory", "Doug Ford", "Rob Ford"],
     "explanation": "Olivia Chow is the Mayor of Toronto, the head of the city's municipal government.",
     "context": "A mayor leads a municipal (local) government, which handles services like transit, water, snow removal and policing." + VERIFY,
     "page": 33, "tags": ["mayor", "toronto", "ontario", "current-facts"]},
    # --- A couple of richer non-time-sensitive curated items ---
    {"id": "curated-freedoms-001", "category": "rightsResponsibilities", "type": "multipleChoice",
     "prompt": "Which is one of the four fundamental freedoms in the Charter?",
     "correct": "Freedom of peaceful assembly", "distractors": ["Freedom to own property", "Freedom from taxation", "Freedom to carry weapons"],
     "explanation": "Peaceful assembly is one of the four fundamental freedoms.",
     "context": "The four fundamental freedoms are: (1) conscience and religion; (2) thought, belief, opinion and expression, including the press; (3) peaceful assembly; and (4) association.",
     "page": 8, "tags": ["charter", "freedoms"]},
]


# Additional fact-driven questions (M8 expansion). Same shape as FACTS.
EXTRA_FACTS = [
    ("What does “responsible government” mean?", "Ministers must have the support of a majority of the elected representatives to govern",
     ["The Governor General is responsible for the government", "Each citizen is responsible for voting", "The Crown governs directly"],
     "government", 18, ["government"], "hard", "Nova Scotia was first to win responsible government (1847–48); Robert Baldwin and Sir Louis-Hippolyte La Fontaine were key champions."),
    ("Who was Sir Louis-Hippolyte La Fontaine?", "A champion of French-language rights and the first head of a responsible government in the Canadas",
     ["The first Prime Minister", "A Métis leader", "An Arctic explorer"],
     "history", 18, ["firsts"], "hard", "Don't confuse him with Sir John A. Macdonald, who was the first Prime Minister."),
    ("What are the three branches of government?", "Executive, legislative and judicial",
     ["Federal, provincial and municipal", "The Sovereign, Senate and Commons", "Liberal, Conservative and NDP"],
     "government", 28, ["government"], "medium", "Don't confuse the three BRANCHES with the three PARTS of Parliament (Sovereign, Senate, House of Commons)."),
    ("How does a bill become law?", "It must pass the House of Commons and the Senate and receive Royal Assent",
     ["The Prime Minister signs it", "The Supreme Court approves it", "Voters approve it in a referendum"],
     "government", 28, ["government"], "medium", None),
    ("Who chooses the Cabinet ministers?", "The Prime Minister",
     ["The Governor General", "The King", "Voters"], "government", 28, ["government"], "medium", None),
    ("Whom does a Member of Parliament represent?", "Everyone in their electoral district (riding)",
     ["Only people who voted for them", "Only their political party", "All Canadians equally"],
     "elections", 30, ["government"], "medium", None),
    ("What is an electoral district also called?", "A riding or constituency",
     ["A province", "A ward", "A precinct"], "elections", 30, ["voting"], "easy", None),
    ("Name two responsibilities of the provincial governments.", "Education and health care",
     ["Defence and currency", "Citizenship and foreign policy", "Criminal law and the postal service"],
     "government", 28, ["government"], "medium", "Federal areas include national defence, foreign policy, currency, criminal law and citizenship."),
    ("Name two responsibilities of the federal government.", "National defence and foreign policy",
     ["Education and health", "Highways and garbage collection", "Property and civil rights"],
     "government", 28, ["government"], "medium", None),
    ("What is the role of the courts?", "To settle disputes and apply the law fairly",
     ["To make the laws", "To enforce the laws", "To collect taxes"], "justice", 36, ["justice"], "easy",
     "Parliament makes the laws; the police enforce them; the courts settle disputes."),
    ("In Canada, may you question the police about their conduct?", "Yes, if you feel you need to",
     ["No, never", "Only with a lawyer", "Only in writing"], "justice", 36, ["justice"], "easy", None),
    ("What is the RCMP?", "Canada's national police force",
     ["A military regiment", "A provincial court", "An intelligence agency"], "justice", 36, ["justice"], "easy",
     "The RCMP also serves as the provincial police everywhere except Ontario and Quebec, which have their own forces."),
    ("Name two documents that contain Canadians' rights and freedoms.", "The Charter of Rights and Freedoms and Magna Carta",
     ["The flag and the anthem", "The Constitution and the dictionary", "The Oath and the passport"],
     "rightsResponsibilities", 8, ["charter"], "medium", None),
    ("Which is an 'additional' Charter right (beyond the four fundamental freedoms)?", "Mobility rights",
     ["Freedom of religion", "Peaceful assembly", "Freedom of the press"],
     "rightsResponsibilities", 8, ["charter"], "hard", "Additional rights include mobility, Aboriginal peoples', official-language and minority-language education rights, and multiculturalism."),
    ("What does the equality of women and men mean in Canada?", "Men and women are equal under the law",
     ["Women and men must share all chores", "Only men may hold office", "Women earn more than men"],
     "rightsResponsibilities", 9, ["equality"], "easy", None),
    ("Which right (from English common law) lets you challenge unlawful detention?", "Habeas corpus",
     ["Magna Carta", "Due process", "Mobility rights"], "rightsResponsibilities", 8, ["charter"], "hard", None),
    ("What is a Francophone?", "A person whose first language is French",
     ["A person from France", "A type of phone", "Anyone who is bilingual"], "whoWeAre", 10, ["languages"], "easy",
     "An Anglophone is a person whose first language is English."),
    ("Which province has the largest population?", "Ontario",
     ["Quebec", "British Columbia", "Alberta"], "economyRegions", 47, ["geography"], "easy", "More than one-third of Canadians live in Ontario."),
    ("What is the largest city in Canada?", "Toronto",
     ["Montreal", "Vancouver", "Ottawa"], "economyRegions", 48, ["geography"], "easy", "Don't confuse Toronto (largest city, Ontario's capital) with Ottawa (Canada's capital)."),
    ("Which provinces are the Prairie provinces?", "Manitoba, Saskatchewan and Alberta",
     ["Ontario, Quebec and Manitoba", "Alberta, BC and Yukon", "Saskatchewan, Manitoba and Ontario"],
     "economyRegions", 48, ["geography"], "medium", None),
    ("Which provinces make up Atlantic Canada?", "Newfoundland and Labrador, PEI, Nova Scotia and New Brunswick",
     ["Quebec, Ontario, NS and NB", "BC, Alberta, Saskatchewan and Manitoba", "Nunavut, NWT, Yukon and NL"],
     "economyRegions", 46, ["geography"], "medium", None),
    ("Where are the Great Lakes?", "Between Ontario and the United States",
     ["In northern Quebec", "In the Prairies", "In Atlantic Canada"], "economyRegions", 48, ["geography"], "easy", None),
    ("What is Canada's highest mountain?", "Mount Logan",
     ["Mount Robson", "Mount Tremblant", "Mount Royal"], "economyRegions", 50, ["geography"], "medium", "Mount Logan is in the Yukon, named after geologist Sir William Logan."),
    ("Where are the world's highest tides?", "The Bay of Fundy",
     ["The Pacific coast", "Hudson Bay", "Lake Superior"], "economyRegions", 46, ["geography"], "medium", "The Bay of Fundy is in Nova Scotia / New Brunswick."),
    ("Which organizations did Canada help found after the Second World War?", "The United Nations and NATO",
     ["The EU and OPEC", "The Commonwealth and ASEAN", "The G20 and WTO"],
     "modernCanada", 24, ["modern"], "medium", "Canada also formed NORAD with the United States."),
    ("When is Canada Day and what does it celebrate?", "July 1 — the anniversary of Confederation",
     ["June 24 — the Fête nationale", "November 11 — the Armistice", "May 24 — Victoria Day"],
     "symbols", 40, ["holidays"], "easy", None),
    ("What is the meaning of the Remembrance Day poppy?", "To honour Canadians who served or died in wars up to the present day",
     ["To celebrate Confederation", "To honour the Sovereign", "To mark the harvest"],
     "symbols", 38, ["holidays"], "easy", "Remembrance Day is November 11."),
    ("What are Canada's official colours?", "Red and white",
     ["Red and gold", "Blue and white", "Red and blue"], "symbols", 38, ["symbols"], "easy", "They were assigned by King George V in 1921."),
    ("What is the first line of the national anthem?", "O Canada! Our home and native land!",
     ["God save our gracious King", "From sea to sea", "The True North strong and free"],
     "symbols", 38, ["anthem"], "easy", None),
    ("Who founded the women's suffrage movement in Canada?", "Dr. Emily Stowe",
     ["Agnes Macphail", "Thérèse Casgrain", "Nellie McClung"], "history", 21, ["firsts"], "hard",
     "Don't confuse her with Agnes Macphail, who was the first female MP (1921)."),
    ("Who is the Sovereign's representative at the federal level?", "The Governor General",
     ["The Prime Minister", "The Speaker of the House", "The Chief Justice"], "government", 28, ["monarchy"], "easy",
     "In a province it's the Lieutenant Governor; in a territory, the Commissioner."),
    ("On D-Day (June 6, 1944), what did Canadians do?", "Stormed and captured Juno Beach in Normandy",
     ["Liberated Italy", "Defended Hong Kong", "Fought at Vimy Ridge"], "history", 22, ["ww2"], "medium",
     "About one in ten Allied soldiers on D-Day was Canadian; Canada later liberated the Netherlands."),
    ("What is Quebec a leading producer of?", "Hydro-electricity and pulp and paper",
     ["Oil and natural gas", "Wheat and potash", "Automobiles and steel"], "economyRegions", 47, ["geography"], "medium", None),
    ("What is Alberta best known for producing?", "Oil and gas",
     ["Pulp and paper", "Fishing", "Wine"], "economyRegions", 49, ["geography"], "easy", "Alberta has the oil sands and is a major beef producer."),
    ("What is Saskatchewan known for?", "Grain, oilseeds, uranium and potash",
     ["Fishing and forestry", "Automobiles", "Shipbuilding"], "economyRegions", 49, ["geography"], "medium", "Saskatchewan is called the 'breadbasket of the world'."),
    ("Which industries are most important to British Columbia?", "Forestry, fishing and mining",
     ["Oil, wheat and cattle", "Automobiles and steel", "Coal and shipbuilding"], "economyRegions", 49, ["geography"], "medium",
     "Vancouver is Canada's Pacific gateway and busiest port."),
    ("Who were the Voyageurs?", "Canoe-travelling fur traders, many based in Montreal",
     ["Arctic explorers", "Railway workers", "Loyalist soldiers"], "history", 14, ["history"], "medium", None),
]


# ---------------------------------------------------------------------------
# BOOKLET: the canonical "Citizenship Study Questions & Answers" (2022),
# converted from short-answer to 4-option multiple choice. Each item:
#   (prompt, correct, [distractors x3], category, page, context)
# Every item MUST carry a context note (Good to know / Keep in mind / Don't confuse).
# ---------------------------------------------------------------------------
BOOKLET = [
    # --- Aboriginal peoples ---
    ("Who are the Aboriginal peoples of Canada?", "The first people to live in Canada",
     ["Settlers who came from France", "United Empire Loyalists", "Fur traders from Britain"],
     "whoWeAre", 10, "Also called Indigenous peoples. The three groups are First Nations, Inuit and Métis."),
    ("From whom are the Métis descended?", "Early French and English fur traders and First Nations women",
     ["Acadian settlers only", "United Empire Loyalists", "Inuit of the Arctic"],
     "whoWeAre", 10, "Most Métis live in the Prairies and speak French, English or Michif."),
    ("How did Aboriginal peoples feel about residential schools?", "They did not welcome them — their language and culture were prohibited",
     ["They welcomed the free education", "They were not affected by them", "They ran the schools themselves"],
     "whoWeAre", 10, "Keep in mind: the Government of Canada apologized for the residential-school system in 2008."),
    ("Which Aboriginal group makes up more than half the population of the Northwest Territories and Nunavut?", "The Inuit",
     ["First Nations", "The Métis", "The Acadians"],
     "whoWeAre", 10, "Inuit means 'the people' in Inuktitut; they live mostly in the Arctic."),
    ("Why are Aboriginal peoples working toward self-government?", "To keep their cultures and languages alive and regain control over decisions affecting them",
     ["To separate from Canada", "To pay lower taxes", "To join the United States"],
     "whoWeAre", 10, "Self-government agreements give communities more control over their own affairs."),
    ("Who has major responsibilities on First Nations reserves?", "Band chiefs and councillors",
     ["The mayor", "The Lieutenant Governor", "The Governor General"],
     "government", 10, "Bands elect chiefs and councillors to run reserve affairs."),

    # --- History ---
    ("Where did the first European settlers in Canada come from?", "France",
     ["Britain", "Spain", "Portugal"],
     "history", 14, "The French settled first; the British came later. Together with Aboriginal peoples they are the three founding peoples."),
    ("Why did early explorers first come to Atlantic Canada?", "To fish and to trade with Aboriginal peoples",
     ["To build railways", "To mine for gold", "To grow wheat"],
     "history", 14, "The rich Atlantic fishery drew Europeans across the ocean."),
    ("Which three industries helped early settlers build communities in the Atlantic region?", "Farming, fishing and shipbuilding",
     ["Oil, gas and mining", "Banking, trade and law", "Fur, timber and railways"],
     "economyRegions", 14, "These industries built strong Atlantic communities."),
    ("Who were the United Empire Loyalists?", "Settlers who left the United States during and after the American Revolution",
     ["French colonists in Quebec", "Chinese railway workers", "Arctic explorers"],
     "history", 14, "About 40,000 Loyalists resettled in what is now Canada."),
    ("When did settlers from France first establish communities on the St. Lawrence River?", "The early 1600s",
     ["The early 1500s", "The late 1700s", "The early 1800s"],
     "history", 14, "New France grew along the St. Lawrence in the 1600s."),
    ("Who are the Acadians?", "Descendants of French colonists who began settling the Maritimes in 1604",
     ["The people of Quebec", "United Empire Loyalists", "First Nations of the Prairies"],
     "history", 14, "Don't confuse Acadians (Maritimes) with the Québécois (Quebec). Many Acadians were deported in 1755 — the Great Upheaval."),
    ("Which trade was important to Canada's economy for more than 300 years?", "The fur trade",
     ["The fishing trade", "The timber trade", "The wheat trade"],
     "history", 14, "The fur trade drove exploration deep into the continent."),
    ("Which company controlled the fur trade?", "The Hudson's Bay Company",
     ["The North American Trading Company", "The East India Company", "The Canadian Pacific Company"],
     "history", 14, "The HBC once governed a vast territory called Rupert's Land."),
    ("In the War of 1812, who invaded Canada and was defeated?", "The United States",
     ["Britain", "France", "Spain"],
     "history", 16, "The failed U.S. invasion ensured Canada would remain independent. Laura Secord and Sir Isaac Brock are war heroes."),
    ("Who became the first leader of a responsible government in the Canadas in 1849?", "Sir Louis-Hippolyte La Fontaine",
     ["Sir John A. Macdonald", "Sir Wilfrid Laurier", "Sir Sam Steele"],
     "history", 18, "He was a champion of French-language rights — a role like an early prime minister."),
    ("Who was Sir Sam Steele?", "A famous frontier hero, Mounted Policeman and soldier",
     ["The first Prime Minister", "A Father of Confederation", "An Arctic explorer"],
     "history", 20, "He helped bring law and order to the West and North."),
    ("Which Act first granted Canadians legislative assemblies elected by the people?", "The Constitution Act of 1791",
     ["The British North America Act, 1867", "The Constitution Act, 1982", "The Quebec Act, 1774"],
     "history", 16, "It also created Upper Canada (Ontario) and Lower Canada (Quebec)."),
    ("What made immigration to western Canada much easier in the late 1800s?", "A railway built across the Prairies to the Pacific",
     ["A highway to the Arctic", "Free ocean travel", "A canal to the Pacific"],
     "history", 20, "The Canadian Pacific Railway (CPR) tied the new country together."),
    ("Who played an important part in building the Canadian Pacific Railway?", "Chinese labourers",
     ["United Empire Loyalists", "Acadian settlers", "Inuit guides"],
     "history", 20, "Many died in the dangerous work and were later charged the discriminatory Head Tax."),
    ("What was the 'Head Tax'?", "A race-based entry fee charged to Chinese immigrants",
     ["A tax on tea", "A property tax", "A fee charged to all newcomers"],
     "history", 20, "Canada formally apologized for the Head Tax in 2006."),
    ("Who was General Sir Arthur Currie?", "Canada's greatest soldier in the First World War",
     ["A Father of Confederation", "The first French-Canadian Prime Minister", "An Arctic explorer"],
     "history", 22, "He commanded the Canadian Corps, including at Vimy Ridge (1917)."),
    ("Approximately how many Canadians served in the First World War?", "More than 600,000",
     ["About 60,000", "About 1.5 million", "About 100,000"],
     "history", 22, "About 60,000 died — the war helped forge a national identity."),
    ("What was the Women's Suffrage Movement?", "An organized effort by women to gain the right to vote",
     ["A labour union", "A temperance society", "A political party"],
     "history", 21, "Dr. Emily Stowe founded the movement; Manitoba was first to give women the vote (1916)."),
    ("What was Quebec's era of rapid change in the 1960s called?", "The Quiet Revolution",
     ["Confederation", "The Great Upheaval", "Patriation"],
     "modernCanada", 24, "It rapidly modernized Quebec's society, economy and government."),
    ("Who are the Québécois?", "The people of Quebec",
     ["The people of the Maritimes", "French fur traders", "The Acadians"],
     "whoWeAre", 24, "The House of Commons recognized that the Québécois form a nation within a united Canada."),

    # --- Confederation & the Constitution ---
    ("What does Confederation refer to?", "The 1867 union of Ontario, Quebec, New Brunswick and Nova Scotia into Canada",
     ["The 1982 Constitution Act", "The end of the War of 1812", "Joining the Commonwealth"],
     "history", 18, "Confederation took effect on July 1, 1867."),
    ("What is the Canadian Constitution?", "The system of laws and conventions by which Canada governs itself",
     ["A single law written in Britain", "The national anthem", "Only the Charter of Rights"],
     "government", 18, "It includes the 1867 and 1982 Constitution Acts and unwritten conventions."),
    ("In what year did Confederation take place?", "1867",
     ["1791", "1812", "1982"],
     "history", 18, "Don't confuse 1867 (Confederation) with 1982 (the Charter)."),
    ("Why is the British North America Act important?", "It created the self-governing Dominion of Canada by uniting four provinces",
     ["It gave women the vote", "It abolished the monarchy", "It created the Charter of Rights"],
     "history", 18, "The BNA Act came into effect in 1867; it is now called the Constitution Act, 1867."),
    ("Which four provinces first formed Confederation?", "Ontario, Quebec, New Brunswick and Nova Scotia",
     ["Ontario, Quebec, Manitoba and British Columbia", "Nova Scotia, New Brunswick, PEI and Newfoundland",
      "Quebec, Ontario, Alberta and Manitoba"],
     "history", 18, "The original four grew to today's ten provinces and three territories."),
    ("Which was the last province to join Canada?", "Newfoundland and Labrador",
     ["British Columbia", "Prince Edward Island", "Alberta"],
     "economyRegions", 18, "Newfoundland and Labrador joined in 1949. (Nunavut, 1999, is a territory, not a province.)"),
    ("Why is the Constitution Act of 1982 important?", "It let Canada amend its Constitution without Britain and added the Charter of Rights",
     ["It created Confederation", "It started the fur trade", "It abolished the Senate"],
     "government", 18, "Bringing the Constitution fully under Canadian control was called 'patriation'."),

    # --- Rights & responsibilities ---
    ("What part of the Constitution legally protects the basic rights and freedoms of Canadians?", "The Canadian Charter of Rights and Freedoms",
     ["The British North America Act", "Magna Carta", "The Criminal Code"],
     "rightsResponsibilities", 8, "The Charter became part of the Constitution in 1982."),
    ("Name a fundamental freedom protected by the Charter.", "Freedom of religion",
     ["The right to a driver's licence", "The right to free housing", "The right to a guaranteed job"],
     "rightsResponsibilities", 9, "The four fundamental freedoms: conscience & religion; thought, belief & expression; peaceful assembly; association."),
    ("Name a legal right protected by the Charter.", "The right to a fair trial",
     ["The right to free university", "The right to a passport at birth", "The right to own a business"],
     "rightsResponsibilities", 9, "Legal rights also include life, liberty and security of the person."),
    ("Who has the right to apply for a Canadian passport?", "Canadian citizens",
     ["Permanent residents", "Anyone living in Canada", "Refugee claimants"],
     "rightsResponsibilities", 9, "Applying for a passport is a right that comes with citizenship."),
    ("What does equality under the law mean in Canada?", "Protection against discrimination based on things like race, religion, sex, age or disability",
     ["Everyone earns the same pay", "Everyone pays the same tax", "Everyone must vote"],
     "rightsResponsibilities", 9, "Equality of women and men is a basic Canadian value."),
    ("Name a responsibility of Canadian citizenship.", "Obeying the law",
     ["Owning property", "Joining the army", "Speaking French"],
     "rightsResponsibilities", 9, "Responsibilities include obeying the law, voting, serving on a jury, helping others and protecting our heritage."),
    ("What do you promise when you take the Oath of Citizenship?", "To be faithful and bear true allegiance to the King and to observe Canada's laws",
     ["To give up your former citizenship", "To serve in the military", "To learn both official languages"],
     "rightsResponsibilities", 9, "The oath now recognizes the Aboriginal and treaty rights of First Nations, Inuit and Métis."),

    # --- Languages ---
    ("What are Canada's two official languages?", "English and French",
     ["English and Spanish", "French and Inuktitut", "English and Mandarin"],
     "whoWeAre", 10, "They have equal status in Parliament and all federal institutions."),
    ("Where do English and French have equal status?", "In Parliament, the federal courts and all federal institutions",
     ["In every store", "In all schools", "In private companies"],
     "whoWeAre", 10, "This is required by the Official Languages Act."),
    ("Which province has the most bilingual Canadians?", "Quebec",
     ["Ontario", "New Brunswick", "British Columbia"],
     "whoWeAre", 10, "Don't confuse: New Brunswick is the only officially bilingual PROVINCE, but Quebec has the most bilingual people."),

    # --- Symbols ---
    ("What does the Canadian flag look like?", "White with a red border at each end and a red maple leaf in the centre",
     ["Red with a single white maple leaf", "Blue and white with a fleur-de-lis", "Red and white horizontal stripes"],
     "symbols", 38, "The maple-leaf flag was adopted in 1965."),
    ("What is Canada's national anthem?", "O Canada",
     ["God Save the King", "The Maple Leaf Forever", "The True North"],
     "symbols", 38, "'God Save the King' is the royal anthem, not the national anthem."),
    ("What is the first line of 'O Canada'?", "O Canada! Our home and native land!",
     ["God save our gracious King", "The True North strong and free", "From sea to sea"],
     "symbols", 38, "The English and French versions have different words."),
    ("Where does the name 'Canada' come from?", "'Kanata', a First Nations word for village",
     ["A French word meaning 'north'", "An English explorer's surname", "A Latin word for 'land'"],
     "symbols", 12, "Jacques Cartier recorded the word in the 1530s."),
    ("What is the tower in the centre of the Parliament buildings called?", "The Peace Tower",
     ["The Clock Tower", "The Victoria Tower", "The CN Tower"],
     "symbols", 40, "Don't confuse the Peace Tower (Ottawa) with the CN Tower (Toronto)."),
    ("What is Canada's own honours system, started in 1967, called?", "The Order of Canada",
     ["The Victoria Cross", "The Order of Merit", "The Cross of Valour"],
     "symbols", 40, "Members may use the letters C.C., O.C. or C.M."),
    ("When is Remembrance Day?", "November 11",
     ["July 1", "October 31", "February 15"],
     "symbols", 38, "We wear a poppy to honour those who served and died in war."),

    # --- Geography ---
    ("What is the capital city of Canada?", "Ottawa",
     ["Toronto", "Montreal", "Quebec City"],
     "economyRegions", 42, "Ottawa is in the province of Ontario."),
    ("Name the five regions of Canada.", "Atlantic, Central Canada, the Prairies, the West Coast and the North",
     ["East, West, North, South and Central", "Maritime, Quebec, Ontario, Prairie and Pacific",
      "Atlantic, Pacific, Arctic, Central and Southern"],
     "economyRegions", 42, "Central Canada (Ontario + Quebec) holds most of the population."),
    ("Where do more than half of Canadians live?", "Southern Quebec and Ontario",
     ["The Prairies", "British Columbia", "The North"],
     "economyRegions", 42, "Most Canadians live in the south, near the U.S. border."),
    ("Where are the Canadian Rockies?", "Along the border between Alberta and British Columbia",
     ["Between Ontario and Quebec", "In the Atlantic region", "In the North"],
     "economyRegions", 50, "Lake Louise and Banff in the Rockies draw visitors worldwide."),
    ("Where are the Great Lakes?", "Along the border between Ontario and the United States",
     ["In northern Quebec", "In the Prairies", "In British Columbia"],
     "economyRegions", 48, "Lake Superior is the largest freshwater lake in the world."),
    ("What are the Prairie provinces?", "Manitoba, Saskatchewan and Alberta",
     ["Ontario, Quebec and Manitoba", "Alberta, British Columbia and Yukon", "New Brunswick, Nova Scotia and PEI"],
     "economyRegions", 48, "They are known for farmland and energy resources."),
    ("Name a major river in Quebec.", "The St. Lawrence River",
     ["The Fraser River", "The Mackenzie River", "The Red River"],
     "economyRegions", 47, "The St. Lawrence is Canada's most important commercial waterway."),
    ("On what date did Nunavut become a territory?", "April 1, 1999",
     ["July 1, 1949", "September 1, 1905", "April 17, 1982"],
     "economyRegions", 46, "Nunavut means 'our land' in Inuktitut."),

    # --- Economy ---
    ("What are the three main types of industry in Canada?", "Natural resource, manufacturing and service",
     ["Farming, fishing and mining", "Banking, retail and tourism", "Oil, gas and forestry"],
     "economyRegions", 44, "Most Canadians today work in the service industry."),
    ("In which industry do most Canadians work?", "The service industry",
     ["Manufacturing", "Natural resources", "Agriculture"],
     "economyRegions", 44, "Over 70% of working Canadians have service-sector jobs."),
    ("Which region is the industrial and manufacturing heartland of Canada?", "Central Canada (Ontario and Quebec)",
     ["The Prairie provinces", "The West Coast", "The Atlantic region"],
     "economyRegions", 47, "Central Canada also holds most of the country's people."),
    ("Which region is known for fertile farmland and valuable energy resources?", "The Prairie provinces",
     ["Central Canada", "The Atlantic region", "The North"],
     "economyRegions", 49, "Manitoba, Saskatchewan and Alberta lead in grain and energy."),

    # --- Federal government ---
    ("Who is the King's representative in Canada?", "The Governor General",
     ["The Prime Minister", "The Lieutenant Governor", "The Speaker of the House"],
     "government", 28, "In a province it's the Lieutenant Governor; in a territory, the Commissioner."),
    ("What do you call the King's representative in a province?", "The Lieutenant Governor",
     ["The Governor General", "The Premier", "The Mayor"],
     "government", 28, "The Governor General represents the King for all of Canada."),
    ("What is Canada's system of government called?", "Parliamentary government",
     ["A republic", "A direct democracy", "A one-party state"],
     "government", 28, "We elect representatives to Parliament, who form the government."),
    ("What are three features of Canada's system of government?", "A federal state, a parliamentary democracy and a constitutional monarchy",
     ["A republic, a democracy and a federation", "A monarchy, a colony and a dominion", "A union, a state and a province"],
     "government", 28, "Mnemonic: Fed-Par-Con."),
    ("What are the three parts of Parliament?", "The King, the House of Commons and the Senate",
     ["Executive, legislative and judicial", "Federal, provincial and municipal", "The PM, the Cabinet and the courts"],
     "government", 28, "Don't confuse the three PARTS of Parliament with the three BRANCHES of government."),
    ("What do you call a law before it is passed?", "A bill",
     ["An act", "A motion", "A statute"],
     "government", 28, "A bill becomes an Act once it is passed and given Royal Assent."),
    ("How does a bill become law?", "It is passed by the House of Commons and the Senate, then given Royal Assent by the Governor General",
     ["The Prime Minister signs it", "The Supreme Court approves it", "Voters approve it in a referendum"],
     "government", 28, "Both chambers must approve it before Royal Assent."),
    ("What are the three levels of government in Canada?", "Federal, provincial/territorial and municipal",
     ["Executive, legislative and judicial", "King, Senate and Commons", "Local, regional and national"],
     "government", 28, "Each level has its own areas of responsibility."),
    ("Name two responsibilities of the federal government.", "National defence and foreign policy",
     ["Education and health care", "Garbage and snow removal", "Fire fighting and policing"],
     "government", 28, "Federal areas also include citizenship and currency."),
    ("Name two responsibilities of provincial/territorial governments.", "Education and health care",
     ["National defence and currency", "Citizenship and foreign policy", "Snow removal and recycling"],
     "government", 28, "Provinces also look after highways and natural resources."),
    ("Name two responsibilities of municipal (local) governments.", "Policing, fire fighting, snow removal and recycling",
     ["National defence and foreign policy", "Citizenship and currency", "Education and health care"],
     "government", 28, "Municipalities handle services that affect the local community."),

    # --- Federal elections ---
    ("What three requirements must you meet to vote in a federal election?", "Be a Canadian citizen, at least 18 years old, and on the voters list",
     ["Be a permanent resident, 16, and a taxpayer", "Be 18, employed and a homeowner", "Be a citizen, 21 and born in Canada"],
     "elections", 30, "Mnemonic: C-18-L (Citizen, 18, List)."),
    ("What is written on a federal election ballot?", "The names of the candidates in your electoral district, in alphabetical order",
     ["Only the names of the parties", "The Prime Minister's name", "A list of policies"],
     "elections", 30, "You vote for a local candidate, not directly for a party or PM."),
    ("How is a government formed after a federal election?", "The party with the most elected representatives becomes the party in power",
     ["The party with the most total votes wins", "The Prime Minister chooses the winner", "The Senate decides"],
     "elections", 30, "Its leader becomes the Prime Minister."),
    ("How is the Prime Minister chosen?", "He or she is the leader of the party with the most elected Members of Parliament",
     ["Elected directly by all voters", "Appointed by the King", "Chosen by the Senate"],
     "elections", 30, "You don't vote for the PM directly — you vote for your local MP."),
    ("When must a federal election be held?", "On the third Monday of October, four years after the last election (the PM may call one sooner)",
     ["Every two years", "Every six years", "Whenever the King decides"],
     "elections", 30, "The Prime Minister may ask the Governor General to call an earlier election."),
    ("What is the role of the opposition parties?", "To oppose or try to improve government proposals",
     ["To run the government", "To appoint the Senate", "To call elections"],
     "elections", 30, "The party with the second-most seats is the Official Opposition."),
    ("What is a voter information card?", "It confirms you are on the voters list and tells you when and where to vote",
     ["A ballot", "A passport", "A party membership card"],
     "elections", 30, "If you don't receive one, contact Elections Canada."),
    ("Who can run as a candidate in a federal election?", "Any Canadian citizen who is at least 18 years old",
     ["Only members of a political party", "Only people born in Canada", "Anyone over 16"],
     "elections", 30, "Candidates run to become the MP for an electoral district."),
    ("Whom do Canadians vote for in a federal election?", "A Member of Parliament for their electoral district",
     ["The Prime Minister directly", "The Governor General", "A Senator"],
     "elections", 30, "The candidate with the most votes becomes the MP for that district."),
    ("What do political parties do?", "They share ideas about government and develop a platform of plans",
     ["They run the courts", "They appoint judges", "They collect taxes"],
     "elections", 30, "If a party wins the most seats, it forms the government and carries out its platform."),

    # --- Unique high-value facts (kept from earlier set, not in the booklet) ---
    ("What is the significance of the discovery of insulin?", "It treats diabetes and has saved millions of lives",
     ["It cured polio", "It powered the first pacemaker", "It ended a famine"],
     "history", 26, "Sir Frederick Banting and Charles Best discovered it in Toronto in 1922."),
    ("What was the 'Underground Railroad'?", "A network that helped enslaved people escape to freedom in Canada",
     ["Canada's first subway", "An early railway company", "A wartime supply route"],
     "history", 18, "Thousands of refugees reached safety in British North America before the U.S. Civil War."),
    ("Who is considered the 'Father of Manitoba'?", "Louis Riel",
     ["Sir John A. Macdonald", "Sir Sam Steele", "Sir Arthur Currie"],
     "history", 20, "The Métis leader led resistance that brought Manitoba into Confederation in 1870."),
    ("Who was the first French-Canadian Prime Minister?", "Sir Wilfrid Laurier",
     ["Sir John A. Macdonald", "Sir Louis-Hippolyte La Fontaine", "Sir George-Étienne Cartier"],
     "history", 18, "His portrait appears on the $5 bill."),
    ("What is the highest court in Canada?", "The Supreme Court of Canada",
     ["The Federal Court", "The House of Commons", "The Court of Appeal"],
     "justice", 36, "It has the final word on questions of law."),
    ("What does the 'presumption of innocence' mean?", "You are considered innocent until proven guilty",
     ["You must prove you are innocent", "The police decide guilt", "Everyone is assumed guilty"],
     "justice", 36, "It is a cornerstone of Canada's justice system."),
    ("Until what age may a Senator serve?", "Age 75",
     ["Age 65", "Age 70", "There is no age limit"],
     "government", 28, "Senators are appointed by the Governor General on the PM's advice."),
    ("What is Canada's national summer sport?", "Lacrosse",
     ["Hockey", "Soccer", "Baseball"],
     "symbols", 40, "Hockey is the national WINTER sport; lacrosse is the national SUMMER sport."),
    ("Which is the busiest and largest port in Canada?", "Vancouver",
     ["Halifax", "Montreal", "Toronto"],
     "economyRegions", 49, "Vancouver is Canada's gateway to the Asia-Pacific."),
    ("Which province has its own half-hour time zone?", "Newfoundland and Labrador",
     ["Nova Scotia", "Prince Edward Island", "Manitoba"],
     "economyRegions", 46, "Newfoundland time is 30 minutes ahead of Atlantic time."),
    ("Where does Canada rank among the world's largest countries by area?", "Second largest",
     ["Largest", "Third largest", "Fifth largest"],
     "economyRegions", 42, "Only Russia is larger. Canada's motto is 'A Mari usque ad Mare' — from sea to sea."),
]


def build_booklet():
    out = []
    for i, (prompt, correct, distract, cat, page, ctx) in enumerate(BOOKLET):
        out.append(mk(f"bk-{i:03d}", prompt, correct, distract, cat, page, ["official"], "medium",
                      context=ctx, explanation=f"The correct answer is {correct}."))
    return out


# ---------------------------------------------------------------------------
# PROVINCE_FACTS: stable, province-tagged questions (industries + region) so each
# user gets a few extra questions relevant to where they live. Current office-
# holders (premier, mayor, Lieutenant Governor…) are handled by current_facts.json.
#   (province, prompt, correct, [distractors x3], category, page, context)
# ---------------------------------------------------------------------------
PROVINCE_FACTS = [
    ("on", "Which industries are most important to Ontario's economy?", "Manufacturing and financial services",
     ["Oil and natural gas", "Fishing and forestry", "Grain and potash"], "economyRegions", 47,
     "Ontario is Canada's most populous province and its manufacturing heartland; Toronto is the financial capital."),
    ("on", "In which region of Canada is Ontario?", "Central Canada",
     ["The Atlantic region", "The Prairie provinces", "The West Coast"], "economyRegions", 47,
     "Central Canada (Ontario and Quebec) is home to more than half of all Canadians."),
    ("qc", "Which industries is Quebec a leading producer of?", "Hydro-electricity, pulp and paper, and mining",
     ["Oil and natural gas", "Wheat and potash", "Automobiles and steel"], "economyRegions", 47,
     "Quebec's many rivers make it Canada's largest producer of hydro-electric power."),
    ("qc", "In which region of Canada is Quebec?", "Central Canada",
     ["The Atlantic region", "The Prairie provinces", "The North"], "economyRegions", 47,
     "Most Quebecers speak French as their first language."),
    ("bc", "Which industries are most important to British Columbia?", "Forestry, fishing and mining",
     ["Oil, wheat and cattle", "Automobiles and steel", "Coal and shipbuilding"], "economyRegions", 49,
     "Vancouver is Canada's busiest port and its Pacific gateway to Asia."),
    ("bc", "In which region of Canada is British Columbia?", "The West Coast",
     ["The Prairie provinces", "Central Canada", "The Atlantic region"], "economyRegions", 49,
     "B.C. lies between the Pacific Ocean and the Rocky Mountains."),
    ("ab", "What is Alberta best known for producing?", "Oil and gas",
     ["Pulp and paper", "Fishing", "Automobiles"], "economyRegions", 49,
     "Alberta has the oil sands and is also a major producer of beef and wheat."),
    ("ab", "In which region of Canada is Alberta?", "The Prairie provinces",
     ["The West Coast", "Central Canada", "The North"], "economyRegions", 49,
     "The Prairie provinces are Manitoba, Saskatchewan and Alberta."),
    ("mb", "Which industries are important to Manitoba?", "Agriculture, mining and hydro-electric power",
     ["Oil sands", "Shipbuilding", "Automobile manufacturing"], "economyRegions", 49,
     "Winnipeg is a major grain and transportation hub. Manitoba has a large Indigenous and Métis population."),
    ("mb", "In which region of Canada is Manitoba?", "The Prairie provinces",
     ["The Atlantic region", "The West Coast", "The North"], "economyRegions", 49,
     "Manitoba is the easternmost of the three Prairie provinces."),
    ("sk", "What is Saskatchewan known for producing?", "Grain, oilseeds, potash and uranium",
     ["Forestry and fishing", "Automobiles", "Hydro-electricity"], "economyRegions", 49,
     "Saskatchewan is sometimes called the 'breadbasket of the world'."),
    ("sk", "In which region of Canada is Saskatchewan?", "The Prairie provinces",
     ["The West Coast", "Central Canada", "The Atlantic region"], "economyRegions", 49,
     "Its capital is Regina; Saskatoon is the largest city."),
    ("ns", "Which industries are important to Nova Scotia?", "Fishing, shipbuilding and tourism",
     ["Oil sands and wheat", "Automobile manufacturing", "Uranium mining"], "economyRegions", 46,
     "Halifax has one of the world's largest natural harbours."),
    ("ns", "In which region of Canada is Nova Scotia?", "The Atlantic region",
     ["Central Canada", "The Prairie provinces", "The West Coast"], "economyRegions", 46,
     "The Atlantic provinces are Newfoundland & Labrador, PEI, Nova Scotia and New Brunswick."),
    ("nb", "Which industries are important to New Brunswick?", "Forestry, fishing and mining",
     ["Oil sands", "Automobile manufacturing", "Wheat and potash"], "economyRegions", 46,
     "New Brunswick is Canada's only officially bilingual province."),
    ("nb", "In which region of Canada is New Brunswick?", "The Atlantic region",
     ["Central Canada", "The Prairie provinces", "The North"], "economyRegions", 46,
     "It shares a border with the U.S. state of Maine."),
    ("nl", "Which industries are important to Newfoundland and Labrador?", "Fishing, oil and mining",
     ["Wheat and cattle", "Automobile manufacturing", "Pulp and paper only"], "economyRegions", 46,
     "It was the last province to join Canada (1949) and has its own half-hour time zone."),
    ("nl", "In which region of Canada is Newfoundland and Labrador?", "The Atlantic region",
     ["Central Canada", "The North", "The West Coast"], "economyRegions", 46,
     "St. John's is the most easterly city in North America."),
    ("pei", "Which industries are important to Prince Edward Island?", "Farming (potatoes), fishing and tourism",
     ["Oil and gas", "Automobile manufacturing", "Uranium mining"], "economyRegions", 46,
     "PEI is Canada's smallest province and the 'birthplace of Confederation' (Charlottetown, 1864)."),
    ("pei", "In which region of Canada is Prince Edward Island?", "The Atlantic region",
     ["Central Canada", "The Prairie provinces", "The West Coast"], "economyRegions", 46,
     "The Confederation Bridge links PEI to the mainland."),
    ("yt", "What is the Yukon especially known for?", "Gold mining (the Klondike Gold Rush)",
     ["Oil sands", "Wheat farming", "Shipbuilding"], "economyRegions", 50,
     "Mount Logan, Canada's highest peak, is in the Yukon. The King's representative here is the Commissioner."),
    ("yt", "In which region of Canada is the Yukon?", "The North",
     ["The West Coast", "The Prairie provinces", "The Atlantic region"], "economyRegions", 50,
     "The three territories — Yukon, NWT and Nunavut — make up the North."),
    ("nt", "What are key industries in the Northwest Territories?", "Mining (diamonds), oil and gas",
     ["Wheat farming", "Automobile manufacturing", "Shipbuilding"], "economyRegions", 50,
     "The NWT is a leading diamond producer. The King's representative here is the Commissioner."),
    ("nt", "In which region of Canada are the Northwest Territories?", "The North",
     ["The Prairie provinces", "Central Canada", "The West Coast"], "economyRegions", 50,
     "Yellowknife is the capital."),
    ("nu", "What is true of Nunavut?", "Most of its people are Inuit, and it was created in 1999",
     ["It is a province", "It is Canada's most populous region", "It borders the United States"], "whoWeAre", 46,
     "Nunavut means 'our land' in Inuktitut; its capital is Iqaluit."),
    ("nu", "In which region of Canada is Nunavut?", "The North",
     ["The Atlantic region", "The Prairie provinces", "Central Canada"], "economyRegions", 46,
     "Nunavut covers a vast area of the Arctic."),
]


def build_province():
    out = []
    for i, (prov, prompt, correct, distract, cat, page, ctx) in enumerate(PROVINCE_FACTS):
        out.append(mk(f"prov-{i:02d}", prompt, correct, distract, cat, page, ["province", "official"], "medium",
                      context=ctx, explanation=f"The correct answer is {correct}.", province=prov))
    return out


def mk(qid, prompt, correct, distractors, category, page, tags, difficulty="medium",
       context=None, explanation=None, time_sensitive=False, province=None):
    q = {
        "id": qid, "category": category, "type": "multipleChoice",
        "prompt": prompt, "options": [correct] + distractors, "correctIndex": 0,
        "explanation": explanation or f"The correct answer is {correct}.",
        "source": {"chapter": CHAPTER_NAMES.get(category, category), "pdfPage": page},
        "difficulty": difficulty, "isTimeSensitive": time_sensitive, "tags": tags,
    }
    if context:
        q["context"] = context
    if province:
        q["provinceTag"] = province
    return q


def build_curated_extra():
    out = []
    for e in CURATED_EXTRA:
        out.append(mk(e["id"], e["prompt"], e["correct"], e["distractors"], e["category"], e["page"],
                      e["tags"], e.get("difficulty", "medium"), e.get("context"), e.get("explanation"),
                      e.get("isTimeSensitive", False), e.get("province")))
    return out


def build_generated():
    out = []
    for i, (prov, cap) in enumerate(CAPITALS):
        out.append(mk(f"gen-cap-fwd-{i:02d}", f"What is the capital of {prov}?", cap,
                      [c for c in ALL_CAPS if c != cap][:3], "economyRegions", 44,
                      ["capital", "geography"], "easy",
                      context=CAP_CONTEXT.get(prov),
                      explanation=f"{cap} is the capital of {prov}."))
    for i, (prov, cap) in enumerate(CAPITALS):
        out.append(mk(f"gen-cap-rev-{i:02d}", f"Which province or territory has {cap} as its capital?", prov,
                      [p for p in ALL_PROV if p != prov][:3], "economyRegions", 44,
                      ["capital", "geography"], "medium",
                      context=CAP_CONTEXT.get(prov),
                      explanation=f"{cap} is the capital of {prov}."))
    for i, (prompt, yr, distract, cat, page, ctx) in enumerate(DATES):
        out.append(mk(f"gen-date-{i:02d}", prompt, yr, distract, cat, page, ["dates"], "medium",
                      context=ctx, explanation=f"The correct year is {yr}."))
    # The canonical booklet questions supersede the older FACTS/EXTRA_FACTS sets,
    # which overlapped heavily; capitals + dates above remain unique and useful.
    out.extend(build_booklet())
    out.extend(build_province())
    return out


def validate(questions):
    errors, seen, cats, ts = [], set(), {}, 0
    for q in questions:
        qid = q.get("id", "?")
        if qid in seen: errors.append(f"duplicate id: {qid}")
        seen.add(qid)
        opts = q.get("options", []); n = len(opts)
        if q.get("type") == "trueFalse":
            if n != 2: errors.append(f"{qid}: trueFalse needs 2 options (has {n})")
        elif n != 4:
            errors.append(f"{qid}: multipleChoice needs 4 options (has {n})")
        ci = q.get("correctIndex", -1)
        if not (0 <= ci < n): errors.append(f"{qid}: correctIndex {ci} out of range")
        if len(set(opts)) != n: errors.append(f"{qid}: duplicate option text")
        if not q.get("explanation"): errors.append(f"{qid}: empty explanation")
        cats[q.get("category", "?")] = cats.get(q.get("category", "?"), 0) + 1
        if q.get("isTimeSensitive"): ts += 1
    return errors, cats, ts


def main():
    with open(JSON_PATH, "r", encoding="utf-8") as f:
        bank = json.load(f)

    extra = build_curated_extra()
    extra_ids = {q["id"] for q in extra}
    regen_prefixes = ("gen-", "bk-", "prov-")
    file_curated = [q for q in bank["questions"]
                    if not q["id"].startswith(regen_prefixes) and q["id"] not in extra_ids]
    curated = file_curated + extra
    curated_ids = {q["id"] for q in curated}
    generated = [q for q in build_generated() if q["id"] not in curated_ids]
    bank["questions"] = curated + generated

    # Enrich any question still missing context (e.g. the hand-authored curated set).
    enriched = 0
    for q in bank["questions"]:
        if not q.get("context") and q["id"] in CURATED_CONTEXT:
            q["context"] = CURATED_CONTEXT[q["id"]]
            enriched += 1

    missing_ctx = [q["id"] for q in bank["questions"] if not q.get("context")]
    bank["version"] = bank.get("version", 1) + 1

    errors, cats, ts = validate(bank["questions"])
    if errors:
        print("VALIDATION FAILED:")
        for e in errors: print("  -", e)
        sys.exit(1)

    with open(JSON_PATH, "w", encoding="utf-8") as f:
        json.dump(bank, f, ensure_ascii=False, indent=2)
        f.write("\n")
    print(f"OK — {len(bank['questions'])} questions "
          f"({len(curated)} curated + {len(generated)} generated), {ts} time-sensitive. "
          f"version={bank['version']}")
    print(f"Context: enriched {enriched} curated; {len(missing_ctx)} still without context.")
    if missing_ctx:
        print("  missing context:", ", ".join(missing_ctx[:20]))
    print("Per category:", dict(sorted(cats.items())))


if __name__ == "__main__":
    main()
