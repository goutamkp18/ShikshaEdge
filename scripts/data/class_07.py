# Verified Karnataka State Board Class 7 Curriculum (2026-27)
# Part 1 Only across all 6 subjects.

CLASS_META = {
    "class_id": "class_7",
    "grade": 7,
    "bundle_id": "bundle_class_07_v1",
    "version": "1.0.0",
    "schema_version": "2.0",
    "board": "Karnataka State Board (KTBS / DSERT)",
    "academic_year": "2026-27",
    "curriculum_coverage": "Part 1 Only (Partial Annual Syllabus: Maths, Science, Social Science, English SL, Kannada FL, Hindi TL)",
    "minimum_app_version": "2.0.0",
    "sources": [
        {"subject": "Mathematics", "textbook": "7th Kannada Maths Part - 1 2026-27.pdf", "part": "Part 1", "chapters": "1-8"},
        {"subject": "Science", "textbook": "7th Kannada Science Part - 1 2026-27.pdf", "part": "Part 1", "chapters": "1-6"},
        {"subject": "Social Science", "textbook": "7th Kannada SS Part 1 2026-27.pdf", "part": "Part 1", "chapters": "1-14"},
        {"subject": "English", "textbook": "7th English SL Part - 1 2026-27.pdf", "part": "Part 1", "chapters": "Units 1-4"},
        {"subject": "Kannada", "textbook": "7th KANNADA FL Part 1 2026-27.pdf", "part": "Part 1", "chapters": "Lessons 1-8"},
        {"subject": "Hindi", "textbook": "7th HINDI TL Part 1 2026-27.pdf", "part": "Part 1", "chapters": "Lessons 1-8"}
    ]
}

SUBJECTS = [
    {
        "id": "c07_math",
        "name": "Mathematics",
        "name_kn": "ಗಣಿತ (Mathematics)",
        "icon_name": "calculate",
        "color_hex": "#4F46E5",
        "order_index": 1,
        "chapters": [
            {
                "id": "c07_math_ch01",
                "title": "Large Numbers, Arithmetic & Algebraic Expressions",
                "title_kn": "ದೊಡ್ಡ ಸಂಖ್ಯೆಗಳು, ಅಂಕಗಣಿತ ಮತ್ತು ಅಕ್ಷರ-ಸಂಖ್ಯೆಗಳ ಉಕ್ತಿಗಳು",
                "recap": "Work with Lakhs and Crores, evaluate arithmetic expressions using brackets/order of operations, and write algebraic expressions using letters like x, n.",
                "recap_kn": "ಲಕ್ಷ ಮತ್ತು ಕೋಟಿ ಸಂಖ್ಯೆಗಳು, ಆವರಣ ಚಿಹ್ನೆಗಳೊಂದಿಗೆ ಅಂಕಗಣಿತದ ಉಕ್ತಿಗಳು ಮತ್ತು ಅಕ್ಷರ-ಸಂಖ್ಯೆಗಳ (Algebraic) ಉಕ್ತಿಗಳನ್ನು ಕಲಿಯಿರಿ.",
                "terms": [
                    ("Variable", "ಚರಾಕ್ಷರ", "A letter (x, y, n) representing an unknown or changing number.", "ಬದಲಾಗುವ ಸಂಖ್ಯೆಯನ್ನು ಸೂಚಿಸುವ ಅಕ್ಷರ."),
                    ("1 Lakh", "1 ಲಕ್ಷ", "1,00,000 = 100 × 1,000.", "1,00,000 = 100 ಸಾವಿರ.")
                ],
                "formula": "Evaluate brackets first -> Multiplication/Division -> Addition/Subtraction",
                "formula_kn": "ಮೊದಲು ಆವರಣ (Brackets) -> ಗುಣಾಕಾರ/ಭಾಗಾಕಾರ -> ಸಂಕಲನ/ವ್ಯವಕಲನ",
                "widget": "place_value",
                "example": ("If a notebook costs ₹20, cost of n notebooks is 20n.", "ಒಂದು ಪುಸ್ತಕದ ಬೆಲೆ ₹20 ಆದರೆ, n ಪುಸ್ತಕಗಳ ಬೆಲೆ 20n."),
                "mistake": ("Evaluating left-to-right blindly: 2 + 3 × 4 = 2 + 12 = 14, NOT 20.", "2 + 3 × 4 ಅನ್ನು 5 × 4 = 20 ಎಂದು ತಪ್ಪಾಗಿ ಮಾಡುವುದು."),
                "quiz_seeds": [
                    ("What is 2 + 3 × 4?", "2 + 3 × 4 ಬೆಲೆ ಎಷ್ಟು?", ["14", "20", "24", "9"], 0, "Multiply 3 × 4 first.", "ಮೊದಲು 3 × 4 ಗುಣಿಸಿ."),
                    ("How many thousands make 1 Lakh?", "ಎಷ್ಟು ಸಾವಿರಗಳು ಸೇರಿ 1 ಲಕ್ಷವಾಗುತ್ತದೆ?", ["100", "10", "1,000", "50"], 0, "1,00,000 ÷ 1,000 = 100.", "1,00,000 ÷ 1,000 = 100."),
                    ("If x = 5, what is the value of 3x + 2?", "x = 5 ಆದರೆ, 3x + 2 ಬೆಲೆ ಎಷ್ಟು?", ["17", "15", "10", "37"], 0, "3(5) + 2 = 15 + 2 = 17.", "3(5) + 2 = 17."),
                    ("Evaluate: (10 - 4) × 2", "(10 - 4) × 2 ಬೆಲೆ ಕಂಡುಹಿಡಿಯಿರಿ:", ["12", "2", "16", "20"], 0, "Solve bracket (10-4)=6 first.", "ಮೊದಲು ಆವರಣ (10-4)=6 ಬಿಡಿಸಿ."),
                    ("Write an expression for '7 added to y':", "'y ಗೆ 7 ಕೂಡಿಸಿದಾಗ' ಉಕ್ತಿ ಬರೆಯಿರಿ:", ["y + 7", "7y", "y - 7", "7 ÷ y"], 0, "Addition uses +.", "ಕೂಡಿಸಲು + ಚಿಹ್ನೆ ಬಳಸಿ."),
                ]
            },
            {
                "id": "c07_math_ch02",
                "title": "Decimals & Operations with Fractions",
                "title_kn": "ದಶಮಾಂಶಗಳು ಮತ್ತು ಭಿನ್ನರಾಶಿಗಳೊಂದಿಗೆ ಕ್ರಿಯೆಗಳು",
                "recap": "Decimals represent tenths (0.1), hundredths (0.01). Multiply fractions by multiplying numerators and denominators; divide by multiplying by reciprocal.",
                "recap_kn": "ದಶಮಾಂಶಗಳು ಹತ್ತನೇ (0.1) ಮತ್ತು ನೂರನೇ (0.01) ಭಾಗಗಳನ್ನು ತೋರಿಸುತ್ತವೆ. ಭಿನ್ನರಾಶಿಗಳ ಗುಣಾಕಾರ ಮತ್ತು ಭಾಗಾಕಾರ ನಿಯಮ ಕಲಿಯಿರಿ.",
                "terms": [
                    ("Tenth (0.1)", "ಹತ್ತನೇ ಒಂದು", "1/10 = 0.1.", "1/10 = 0.1."),
                    ("Reciprocal", "ವ್ಯುತ್ಕ್ರಮ", "Flipping numerator and denominator (reciprocal of 2/3 is 3/2).", "ಅಂಶ ಮತ್ತು ಛೇದ ಅದಲು ಬದಲು ಮಾಡುವುದು.")
                ],
                "formula": "(a/b) × (c/d) = (a×c)/(b×d) | (a/b) ÷ (c/d) = (a/b) × (d/c)",
                "formula_kn": "(a/b) × (c/d) = (a×c)/(b×d)",
                "widget": "fraction",
                "example": ("(2/3) × (3/4) = 6/12 = 1/2.", "(2/3) × (3/4) = 6/12 = 1/2."),
                "mistake": ("Thinking 0.5 < 0.25 because 5 < 25 (actually 0.50 > 0.25).", "0.5 ಕ್ಕಿಂತ 0.25 ದೊಡ್ಡದು ಎಂದು ತಪ್ಪಾಗಿ ಭಾವಿಸುವುದು."),
                "quiz_seeds": [
                    ("Which decimal is greater: 0.6 or 0.45?", "ಯಾವ ದಶಮಾಂಶ ದೊಡ್ಡದು: 0.6 ಅಥವಾ 0.45?", ["0.6", "0.45", "Equal", "Cannot say"], 0, "0.60 > 0.45.", "0.60 > 0.45."),
                    ("What is 0.4 + 0.35?", "0.4 + 0.35 ಎಷ್ಟು?", ["0.75", "0.39", "0.70", "4.35"], 0, "Align decimal points: 0.40 + 0.35.", "ದಶಮಾಂಶ ಬಿಂದು ಒಂದೇ ಸಾಲಿನಲ್ಲಿಡಿ."),
                    ("What is (1/2) × (1/3)?", "(1/2) × (1/3) ಎಷ್ಟು?", ["1/6", "2/5", "1/5", "2/3"], 0, "Multiply tops and bottoms.", "1×1 / 2×3 = 1/6."),
                    ("What is the reciprocal of 3/5?", "3/5 ರ ವ್ಯುತ್ಕ್ರಮ ಯಾವುದು?", ["5/3", "3/5", "2/5", "1/5"], 0, "Swap numerator and denominator.", "ಅಂಶ ಮತ್ತು ಛೇದ ಬದಲಿಸಿ."),
                    ("Write 7/100 as a decimal:", "7/100 ನ್ನು ದಶಮಾಂಶದಲ್ಲಿ ಬರೆಯಿರಿ:", ["0.07", "0.7", "7.0", "0.007"], 0, "Two decimal places for hundredths.", "ನೂರನೇ ಸ್ಥಾನಕ್ಕೆ ಎರಡು ದಶಮಾಂಶ ಸ್ಥಾನಗಳು."),
                ]
            },
            {
                "id": "c07_math_ch03",
                "title": "Parallel Lines, Transversals & Triangles",
                "title_kn": "ಸಮಾಂತರ ರೇಖೆಗಳು ಮತ್ತು ತ್ರಿಭುಜಗಳು (Lines & Triangles)",
                "recap": "Parallel lines never meet. When a transversal cuts parallel lines, corresponding and alternate interior angles are equal. Sum of angles in any triangle is 180°.",
                "recap_kn": "ಸಮಾಂತರ ರೇಖೆಗಳು ಎಂದಿಗೂ ಸಂಧಿಸುವುದಿಲ್ಲ. ತ್ರಿಭುಜದ ಮೂರು ಒಳಕೋನಗಳ ಮೊತ್ತ ಯಾವಾಗಲೂ 180° ಆಗಿರುತ್ತದೆ.",
                "terms": [
                    ("Parallel Lines", "ಸಮಾಂತರ ರೇಖೆಗಳು", "Lines in the same plane that never intersect.", "ಒಂದೇ ಸಮತಲದಲ್ಲಿ ಎಂದಿಗೂ ಸಂಧಿಸದ ರೇಖೆಗಳು."),
                    ("Triangle Angle Sum", "ತ್ರಿಭುಜದ ಕೋನಗಳ ಮೊತ್ತ", "Angle A + Angle B + Angle C = 180°.", "ಮೂರು ಕೋನಗಳ ಮೊತ್ತ = 180°.")
                ],
                "formula": "Sum of 3 angles of a triangle = 180°",
                "formula_kn": "ತ್ರಿಭುಜದ ಒಳಕೋನಗಳ ಮೊತ್ತ = 180°",
                "widget": "shapes",
                "example": ("If two angles of a triangle are 60° and 70°, the third is 180° - 130° = 50°.", "ತ್ರಿಭುಜದ ಎರಡು ಕೋನಗಳು 60° ಮತ್ತು 70° ಆದರೆ, ಮೂರನೇ ಕೋನ 50°."),
                "mistake": ("Thinking a triangle can have two 90° angles.", "ತ್ರಿಭುಜದಲ್ಲಿ ಎರಡು 90° ಕೋನಗಳಿರಬಹುದು ಎಂದು ಭಾವಿಸುವುದು."),
                "quiz_seeds": [
                    ("What is the sum of all interior angles of a triangle?", "ತ್ರಿಭುಜದ ಎಲ್ಲಾ ಒಳಕೋನಗಳ ಮೊತ್ತ ಎಷ್ಟು?", ["180°", "90°", "360°", "100°"], 0, "Always 180 degrees.", "ಯಾವಾಗಲೂ 180°."),
                    ("If two angles of a triangle are 50° and 60°, find the 3rd angle:", "ತ್ರಿಭುಜದ ಎರಡು ಕೋನಗಳು 50° ಮತ್ತು 60° ಆದರೆ, 3ನೇ ಕೋನ:", ["70°", "80°", "60°", "90°"], 0, "180 - (50 + 60) = 70°.", "180 - 110 = 70°."),
                    ("Lines that never meet are called:", "ಎಂದಿಗೂ ಸಂಧಿಸದ ರೇಖೆಗಳನ್ನು ಏನೆನ್ನುತ್ತಾರೆ?", ["Parallel lines", "Intersecting lines", "Perpendicular lines", "Rays"], 0, "Like railway tracks.", "ಸಮಾಂತರ ರೇಖೆಗಳು."),
                    ("In an equilateral triangle, each angle measures:", "ಸಮಬಾಹು ತ್ರಿಭುಜದಲ್ಲಿ ಪ್ರತಿ ಕೋನದ ಅಳತೆ:", ["60°", "90°", "45°", "120°"], 0, "180° ÷ 3 = 60°.", "180° ÷ 3 = 60°."),
                    ("A line that intersects two or more lines is a:", "ಎರಡು ಅಥವಾ ಹೆಚ್ಚು ರೇಖೆಗಳನ್ನು ಛೇದಿಸುವ ರೇಖೆ:", ["Transversal", "Radius", "Chord", "Bisector"], 0, "Cuts across lines.", "ಛೇದಕ ರೇಖೆ."),
                ]
            }
        ]
    },
    {
        "id": "c07_sci",
        "name": "Science",
        "name_kn": "ವಿಜ್ಞಾನ (Science)",
        "icon_name": "science",
        "color_hex": "#16A34A",
        "order_index": 2,
        "chapters": [
            {
                "id": "c07_sci_ch01",
                "title": "Acids, Bases and Neutral Substances",
                "title_kn": "ಆಮ್ಲೀಯ, ಪ್ರತ್ಯಾಮ್ಲೀಯ ಮತ್ತು ತಟಸ್ಥ ವಸ್ತುಗಳು",
                "recap": "Acids taste sour and turn blue litmus red. Bases feel soapy, taste bitter, and turn red litmus blue. Neutralisation forms salt and water.",
                "recap_kn": "ಆಮ್ಲಗಳು ಹುಳಿಯಾಗಿದ್ದು ನೀಲಿ ಲಿಟ್ಮಸ್ ಅನ್ನು ಕೆಂಪು ಮಾಡುತ್ತವೆ. ಪ್ರತ್ಯಾಮ್ಲಗಳು ಕಹಿಯಾಗಿದ್ದು ಕೆಂಪು ಲಿಟ್ಮಸ್ ಅನ್ನು ನೀಲಿ ಮಾಡುತ್ತವೆ.",
                "terms": [
                    ("Acid", "ಆಮ್ಲ", "Lemon juice, vinegar, curd (turns blue litmus red).", "ನಿಂಬೆ ರಸ, ಮೊಸರು (ನೀಲಿ ಲಿಟ್ಮಸ್ -> ಕೆಂಪು)."),
                    ("Base", "ಪ್ರತ್ಯಾಮ್ಲ", "Soap, baking soda, lime water (turns red litmus blue).", "ಸೋಪ್, ಅಡುಗೆ ಸೋಡಾ (ಕೆಂಪು ಲಿಟ್ಮಸ್ -> ನೀಲಿ)."),
                    ("Neutralisation", "ತಟಸ್ಥೀಕರಣ", "Acid + Base -> Salt + Water + Heat.", "ಆಮ್ಲ + ಪ್ರತ್ಯಾಮ್ಲ -> ಲವಣ + ನೀರು.")
                ],
                "formula": "Acid + Base -> Salt + Water",
                "formula_kn": "ಆಮ್ಲ + ಪ್ರತ್ಯಾಮ್ಲ -> ಲವಣ + ನೀರು",
                "widget": "acids_bases",
                "example": ("Antacids (a mild base) neutralise excess stomach acid during acidity.", "ಹೊಟ್ಟೆ ಉರಿ ಕಡಿಮೆ ಮಾಡಲು ಆಂಟಾಸಿಡ್ (ಪ್ರತ್ಯಾಮ್ಲ) ಬಳಸುತ್ತಾರೆ."),
                "mistake": ("Tasting unknown laboratory chemicals to check if they are acidic.", "ಪ್ರಯೋಗಾಲಯದ ರಾಸಾಯನಿಕಗಳನ್ನು ರುಚಿ ನೋಡಿ ಪರೀಕ್ಷಿಸುವುದು (ಅಪಾಯಕಾರಿ!)."),
                "quiz_seeds": [
                    ("Lemon juice turns blue litmus paper:", "ನಿಂಬೆ ರಸವು ನೀಲಿ ಲಿಟ್ಮಸ್ ಕಾಗದವನ್ನು ಯಾವ ಬಣ್ಣಕ್ಕೆ ತಿರುಗಿಸುತ್ತದೆ?", ["Red", "Green", "Yellow", "No change"], 0, "Lemon contains citric acid.", "ಕೆಂಪು ಬಣ್ಣಕ್ಕೆ."),
                    ("Soap solution is basic; it turns red litmus:", "ಸೋಪ್ ದ್ರಾವಣವು ಪ್ರತ್ಯಾಮ್ಲೀಯ; ಅದು ಕೆಂಪು ಲಿಟ್ಮಸ್ ಅನ್ನು ಹೀಗೆ ಬದಲಿಸುತ್ತದೆ:", ["Blue", "Red", "Orange", "Colourless"], 0, "Bases turn red litmus blue.", "ನೀಲಿ ಬಣ್ಣಕ್ಕೆ."),
                    ("Reaction between an acid and a base is called:", "ಆಮ್ಲ ಮತ್ತು ಪ್ರತ್ಯಾಮ್ಲದ ನಡುವಿನ ರಾಸಾಯನಿಕ ಕ್ರಿಯೆ:", ["Neutralisation", "Evaporation", "Rusting", "Melting"], 0, "Produces salt and water.", "ತಟಸ್ಥೀಕರಣ."),
                    ("Turmeric indicator turns what colour in a basic soap solution?", "ಅರಿಶಿನ ಸೂಚಕವು ಪ್ರತ್ಯಾಮ್ಲೀಯ ಸೋಪ್ ದ್ರಾವಣದಲ್ಲಿ ಯಾವ ಬಣ್ಣಕ್ಕೆ ತಿರುಗುತ್ತದೆ?", ["Reddish-brown", "Blue", "Black", "White"], 0, "Think of a soap stain on turmeric curry!", "ಕೆಂಪು-ಕಂದು ಬಣ್ಣ."),
                    ("Pure distilled water is:", "ಶುದ್ಧ ಭಟ್ಟಿ ಇಳಿಸಿದ ನೀರು:", ["Neutral", "Strong acid", "Strong base", "Salty"], 0, "Neither acidic nor basic.", "ತಟಸ್ಥ."),
                ]
            },
            {
                "id": "c07_sci_ch02",
                "title": "Electricity: Circuits & Components",
                "title_kn": "ವಿದ್ಯುಚ್ಛಕ್ತಿ: ಮಂಡಲಗಳು ಮತ್ತು ಅದರ ಘಟಕಗಳು",
                "recap": "An electric circuit needs a cell, switch, and load (bulb) connected by conductors. Conductors allow current; insulators block it.",
                "recap_kn": "ವಿದ್ಯುತ್ ಮಂಡಲದಲ್ಲಿ ಕೋಶ (Cell), ಸ್ವಿಚ್ ಮತ್ತು ಬಲ್ಬ್ ವಾಹಕ ತಂತಿಗಳಿಂದ ಜೋಡಿಸಲ್ಪಟ್ಟಿರುತ್ತವೆ. ವಾಹಕಗಳು ವಿದ್ಯುತ್ ಹರಿಸುತ್ತವೆ; ಅವಾಹಕಗಳು ತಡೆಯುತ್ತವೆ.",
                "terms": [
                    ("Conductor", "ವಿದ್ಯುತ್ ವಾಹಕ", "Allows electric current (Copper, Iron, Aluminium).", "ವಿದ್ಯುತ್ ಹರಿಯಲು ಬಿಡುವ ವಸ್ತು (ತಾಮ್ರ, ಕಬ್ಬಿಣ)."),
                    ("Insulator", "ವಿದ್ಯುತ್ ಅವಾಹಕ", "Blocks electric current (Plastic, Rubber, Dry wood).", "ವಿದ್ಯುತ್ ತಡೆಯುವ ವಸ್ತು (ಪ್ಲಾಸ್ಟಿಕ್, ರಬ್ಬರ್).")
                ],
                "formula": "Closed Switch -> Complete Circuit (Bulb Glows) | Open Switch -> Off",
                "formula_kn": "ಮುಚ್ಚಿದ ಸ್ವಿಚ್ -> ಪೂರ್ಣ ಮಂಡಲ (ಬಲ್ಬ್ ಉರಿಯುತ್ತದೆ)",
                "widget": "circuit",
                "example": ("Electric wires have copper inside (conductor) and plastic outside (insulator for safety).", "ವಿದ್ಯುತ್ ತಂತಿಗಳ ಒಳಗೆ ತಾಮ್ರ (ವಾಹಕ) ಮತ್ತು ಹೊರಗೆ ಸುರಕ್ಷತೆಗಾಗಿ ಪ್ಲಾಸ್ಟಿಕ್ (ಅವಾಹಕ) ಇರುತ್ತದೆ."),
                "mistake": ("Thinking an 'open' switch means the bulb is ON (in circuits, 'closed' = ON, 'open' = OFF).", "ಓಪನ್ ಸ್ವಿಚ್ ಎಂದರೆ ಬಲ್ಬ್ ON ಎಂದು ತಪ್ಪಾಗಿ ಭಾವಿಸುವುದು."),
                "quiz_seeds": [
                    ("Which material is a good conductor of electricity?", "ವಿದ್ಯುತ್‌ನ ಉತ್ತಮ ವಾಹಕ ಯಾವುದು?", ["Copper", "Rubber", "Plastic", "Dry wood"], 0, "Metals like copper conduct electricity.", "ತಾಮ್ರ."),
                    ("Why are electric wire handles covered with plastic or rubber?", "ವಿದ್ಯುತ್ ತಂತಿ ಮತ್ತು ಉಪಕರಣಗಳ ಹಿಡಿಗೆ ಪ್ಲಾಸ್ಟಿಕ್/ರಬ್ಬರ್ ಏಕೆ ಹಾಕುತ್ತಾರೆ?", ["They are insulators and prevent shock", "To make them heavy", "To increase current", "For smell"], 0, "Insulators block current.", "ಅವಾಹಕಗಳು ಶಾಕ್ ತಡೆಯುತ್ತವೆ."),
                    ("A bulb glows only when the circuit is:", "ಬಲ್ಬ್ ಯಾವಾಗ ಉರಿಯುತ್ತದೆ?", ["Closed (complete)", "Open (broken)", "Missing battery", "Disconnected"], 0, "Current needs a closed loop.", "ಮುಚ್ಚಿದ (ಪೂರ್ಣ) ಮಂಡಲದಲ್ಲಿ."),
                    ("Combining two or more electric cells creates a:", "ಎರಡು ಅಥವಾ ಹೆಚ್ಚು ವಿದ್ಯುತ್ ಕೋಶಗಳನ್ನು ಸೇರಿಸಿದಾಗ ಆಗುವುದು:", ["Battery", "Magnet", "Switch", "Fuse"], 0, "Used in torches and remotes.", "ಬ್ಯಾಟರಿ."),
                    ("Which component opens or closes an electric circuit?", "ವಿದ್ಯುತ್ ಮಂಡಲವನ್ನು ತೆರೆಯುವ ಅಥವಾ ಮುಚ್ಚುವ ಘಟಕ ಯಾವುದು?", ["Switch", "Wire", "Bulb", "Plastic tape"], 0, "Controls flow of current.", "ಸ್ವಿಚ್."),
                ]
            },
            {
                "id": "c07_sci_ch03",
                "title": "Metals, Non-metals & Physical/Chemical Changes",
                "title_kn": "ಲೋಹಗಳು-ಅಲೋಹಗಳು ಮತ್ತು ಭೌತ-ರಾಸಾಯನಿಕ ಬದಲಾವಣೆಗಳು",
                "recap": "Metals are lustrous, malleable, and good conductors. Physical changes (melting ice) are reversible without new substances; chemical changes (rusting) form new substances.",
                "recap_kn": "ಲೋಹಗಳು ಹೊಳಪು ಮತ್ತು ವಾಹಕ ಗುಣ ಹೊಂದಿವೆ. ಭೌತ ಬದಲಾವಣೆಯಲ್ಲಿ ಹೊಸ ವಸ್ತು ಉಂಟಾಗುವುದಿಲ್ಲ; ರಾಸಾಯನಿಕ ಬದಲಾವಣೆಯಲ್ಲಿ (ತುಕ್ಕು ಹಿಡಿಯುವುದು) ಹೊಸ ವಸ್ತು ಉಂಟಾಗುತ್ತದೆ.",
                "terms": [
                    ("Physical Change", "ಭೌತ ಬದಲಾವಣೆ", "Change in shape/state only; no new substance (Melting ice).", "ಆಕಾರ/ಸ್ಥಿತಿ ಮಾತ್ರ ಬದಲಾಗುತ್ತದೆ; ಹೊಸ ವಸ್ತು ಇಲ್ಲ."),
                    ("Chemical Change", "ರಾಸಾಯನಿಕ ಬದಲಾವಣೆ", "New substance formed (Rusting of iron, burning paper).", "ಹೊಸ ವಸ್ತು ಉಂಟಾಗುತ್ತದೆ (ತುಕ್ಕು, ಕಾಗದ ಸುಡುವುದು).")
                ],
                "formula": "Iron + Oxygen + Water -> Iron Oxide (Rust)",
                "formula_kn": "ಕಬ್ಬಿಣ + ಆಮ್ಲಜನಕ + ನೀರು -> ತುಕ್ಕು (Iron Oxide)",
                "widget": "classify",
                "example": ("Painting or galvanising iron prevents rust by blocking air and moisture.", "ಕಬ್ಬಿಣಕ್ಕೆ ಬಣ್ಣ ಬಳಿಯುವುದರಿಂದ ಗಾಳಿ ಮತ್ತು ತೇವಾಂಶ ತಡೆದು ತುಕ್ಕು ನಿಲ್ಲಿಸಬಹುದು."),
                "mistake": ("Thinking dissolving sugar in water is a chemical change (it is physical, sugar can be recovered).", "ನೀರಿನಲ್ಲಿ ಸಕ್ಕರೆ ಕರಗುವುದು ರಾಸಾಯನಿಕ ಬದಲಾವಣೆ ಎಂದು ಭಾವಿಸುವುದು."),
                "quiz_seeds": [
                    ("Which is a chemical change?", "ರಾಸಾಯನಿಕ ಬದಲಾವಣೆ ಯಾವುದು?", ["Rusting of iron", "Melting of ice", "Folding paper", "Cutting wood"], 0, "Forms new substance (rust).", "ಕಬ್ಬಿಣ ತುಕ್ಕು ಹಿಡಿಯುವುದು."),
                    ("Which metal is liquid at room temperature?", "ಕೋಣೆಯ ಉಷ್ಣಾಂಶದಲ್ಲಿ ದ್ರವರೂಪದಲ್ಲಿರುವ ಲೋಹ ಯಾವುದು?", ["Mercury", "Iron", "Copper", "Gold"], 0, "Used in clinical thermometers.", "ಪಾದರಸ (Mercury)."),
                    ("Which property means metals can be beaten into thin sheets?", "ಲೋಹಗಳನ್ನು ಬಡಿದು ತೆಳುವಾದ ಹಾಳೆಗಳಾಗಿ ಮಾಡುವ ಗುಣ:", ["Malleability", "Brittleness", "Solubility", "Transparency"], 0, "Aluminium foil uses malleability.", "ಕುಟ್ಯತೆ (Malleability)."),
                    ("What two things are required for iron to rust?", "ಕಬ್ಬಿಣ ತುಕ್ಕು ಹಿಡಿಯಲು ಯಾವ ಎರಡು ಅಂಶಗಳು ಬೇಕು?", ["Oxygen and Water (moisture)", "Only darkness", "Only plastic", "Only nitrogen"], 0, "Air + moisture.", "ಆಮ್ಲಜನಕ ಮತ್ತು ತೇವಾಂಶ."),
                    ("Melting of wax is a:", "ಮೇಣ ಕರಗುವುದು ಯಾವ ಬದಲಾವಣೆ?", ["Physical change", "Chemical change", "Irreversible burn", "Rusting"], 0, "Reversible state change.", "ಭೌತ ಬದಲಾವಣೆ."),
                ]
            }
        ]
    },
    {
        "id": "c07_ss",
        "name": "Social Science",
        "name_kn": "ಸಮಾಜ ವಿಜ್ಞಾನ (Social Science)",
        "icon_name": "public",
        "color_hex": "#0284C7",
        "order_index": 3,
        "chapters": [
            {
                "id": "c07_ss_ch01",
                "title": "Modern India, Mysore State & Bhakti-Sufi",
                "title_kn": "ಮೈಸೂರು ಸಂಸ್ಥಾನ, ಬ್ರಿಟಿಷ್ ಆಳ್ವಿಕೆ ಮತ್ತು ಭಕ್ತಿ-ಸೂಫಿ ಪರಂಪರೆ",
                "recap": "Explore the arrival of Europeans, British rule, Wodeyars/Hyder/Tipu of Mysore, and social harmony taught by Bhakti & Sufi saints.",
                "recap_kn": "ಯುರೋಪಿಯನ್ನರ ಆಗಮನ, ಬ್ರಿಟಿಷ್ ಆಳ್ವಿಕೆ, ಮೈಸೂರು ಸಂಸ್ಥಾನ ಹಾಗೂ ಭಕ್ತಿ ಮತ್ತು ಸೂಫಿ ಸಂತರ ಸಾಮರಸ್ಯದ ಸಂದೇಶವನ್ನು ಕಲಿಯಿರಿ.",
                "terms": [
                    ("Bhakti Movement", "ಭಕ್ತಿ ಪಂಥ", "Devotion, equality, and rejection of caste discrimination.", "ಭಕ್ತಿ, ಸಮಾನತೆ ಮತ್ತು ಜಾತಿಭೇದ ವಿರೋಧ."),
                    ("Battle of Plassey (1757)", "ಪ್ಲಾಸಿ ಕದನ (1757)", "Turning point for British East India Company power.", "ಬ್ರಿಟಿಷ್ ಆಳ್ವಿಕೆಯ ಆರಂಭದ ಪ್ರಮುಖ ಘಟ್ಟ.")
                ],
                "formula": "1498: Vasco da Gama -> 1757: Plassey -> 1799: Fall of Srirangapatna",
                "formula_kn": "1498: ವಾಸ್ಕೋ-ಡ-ಗಾಮ -> 1757: ಪ್ಲಾಸಿ ಕದನ -> 1799: ಶ್ರೀರಂಗಪಟ್ಟಣ",
                "widget": "timeline",
                "example": ("Krishnaraja Wodeyar IV developed Mysore into a model progressive state.", "ನಾಲ್ವಡಿ ಕೃಷ್ಣರಾಜ ಒಡೆಯರ್ ಮೈಸೂರನ್ನು ಮಾದರಿ ರಾಜ್ಯವನ್ನಾಗಿ ಅಭಿವೃದ್ಧಿಪಡಿಸಿದರು."),
                "mistake": ("Confusing the Battle of Plassey (1757) with Buxar (1764).", "ಪ್ಲಾಸಿ ಕದನ (1757) ಮತ್ತು ಬಕ್ಸಾರ್ ಕದನ (1764) ವರ್ಷಗಳನ್ನು ಗೊಂದಲ ಮಾಡಿಕೊಳ್ಳುವುದು."),
                "quiz_seeds": [
                    ("Who discovered the direct sea route from Europe to India in 1498?", "1498 ರಲ್ಲಿ ಯುರೋಪ್‌ನಿಂದ ಭಾರತಕ್ಕೆ ಸಮುದ್ರ ಮಾರ್ಗ ಕಂಡುಹಿಡಿದವರು:", ["Vasco da Gama", "Columbus", "Magellan", "Robert Clive"], 0, "Landed at Calicut.", "ವಾಸ್ಕೋ-ಡ-ಗಾಮ."),
                    ("In which year was the Battle of Plassey fought?", "ಪ್ಲಾಸಿ ಕದನ ಯಾವ ವರ್ಷ ನಡೆಯಿತು?", ["1757", "1857", "1498", "1947"], 0, "Mid-18th century.", "1757."),
                    ("Which ruler of Mysore was known for building KRS Dam & supporting education?", "ಕೆ.ಆರ್.ಎಸ್ ಅಣೆಕಟ್ಟು ಮತ್ತು ಶಿಕ್ಷಣಕ್ಕೆ ಹೆಸರಾದ ಮೈಸೂರು ಅರಸರು:", ["Krishnaraja Wodeyar IV", "Chanakya", "Ashoka", "Babur"], 0, "Maker of Modern Mysore.", "ನಾಲ್ವಡಿ ಕೃಷ್ಣರಾಜ ಒಡೆಯರ್."),
                    ("Bhakti and Sufi saints preached:", "ಭಕ್ತಿ ಮತ್ತು ಸೂಫಿ ಸಂತರು ಏನನ್ನು ಬೋಧಿಸಿದರು?", ["Love, devotion, and human equality", "War and greed", "Caste division", "Taxation"], 0, "Unity and devotion.", "ಪ್ರೀತಿ, ಭಕ್ತಿ ಮತ್ತು ಸಮಾನತೆ."),
                    ("Who was the First Woman Ruler / Brave Queen of Kittoor?", "ಕಿತ್ತೂರಿನ ವೀರ ರಾಣಿ ಯಾರು?", ["Rani Chennamma", "Razia Sultan", "Jijabai", "Nur Jahan"], 0, "Fought the British bravely in 1824.", "ಕಿತ್ತೂರು ರಾಣಿ ಚೆನ್ನಮ್ಮ."),
                ]
            },
            {
                "id": "c07_ss_ch02",
                "title": "Legislature, Executive, Judiciary & Americas",
                "title_kn": "ಶಾಸಕಾಂಗ, ಕಾರ್ಯಾಂಗ, ನ್ಯಾಯಾಂಗ ಮತ್ತು ಅಮೇರಿಕ ಖಂಡಗಳು",
                "recap": "India's government has three organs: Legislature (makes laws), Executive (implements laws), Judiciary (protects justice). Study India's physical divisions and North/South America.",
                "recap_kn": "ಸರ್ಕಾರದ 3 ಅಂಗಗಳು: ಶಾಸಕಾಂಗ (ಕಾನೂನು ರಚನೆ), ಕಾರ್ಯಾಂಗ (ಜಾರಿ) ಮತ್ತು ನ್ಯಾಯಾಂಗ (ನ್ಯಾಯ ರಕ್ಷಣೆ). ಭಾರತ ಮತ್ತು ಅಮೇರಿಕ ಖಂಡಗಳ ಭೂಗೋಳ ಕಲಿಯಿರಿ.",
                "terms": [
                    ("Legislature", "ಶಾಸಕಾಂಗ", "Makes laws (Parliament / Vidhana Soudha).", "ಕಾನೂನುಗಳನ್ನು ರಚಿಸುತ್ತದೆ."),
                    ("Judiciary", "ನ್ಯಾಯಾಂಗ", "Independent courts safeguarding Constitution and justice.", "ಸಂವಿಧಾನ ಮತ್ತು ನ್ಯಾಯವನ್ನು ರಕ್ಷಿಸುವ ನ್ಯಾಯಾಲಯಗಳು.")
                ],
                "formula": "Legislature (Makes Law) | Executive (Implements) | Judiciary (Protects)",
                "formula_kn": "ಶಾಸಕಾಂಗ (ರಚನೆ) | ಕಾರ್ಯಾಂಗ (ಜಾರಿ) | ನ್ಯಾಯಾಂಗ (ನ್ಯಾಯ)",
                "widget": "compass",
                "example": ("The Amazon River in South America is the largest river by water volume.", "ದಕ್ಷಿಣ ಅಮೇರಿಕದ ಅಮೆಜಾನ್ ನದಿಯು ಜಗತ್ತಿನ ಅತಿ ದೊಡ್ಡ ನದಿಯಾಗಿದೆ."),
                "mistake": ("Confusing the Legislature (makes laws) with the Executive (implements laws).", "ಶಾಸಕಾಂಗ ಮತ್ತು ಕಾರ್ಯಾಂಗದ ಕಾರ್ಯಗಳನ್ನು ಗೊಂದಲ ಮಾಡಿಕೊಳ್ಳುವುದು."),
                "quiz_seeds": [
                    ("Which organ of government makes laws?", "ಸರ್ಕಾರದ ಯಾವ ಅಂಗವು ಕಾನೂನುಗಳನ್ನು ರಚಿಸುತ್ತದೆ?", ["Legislature", "Executive", "Judiciary", "Police"], 0, "Parliament at Centre, Vidhana Mandal in State.", "ಶಾಸಕಾಂಗ."),
                    ("Which is the highest court of justice in India?", "ಭಾರತದ ಅತ್ಯುನ್ನತ ನ್ಯಾಯಾಲಯ ಯಾವುದು?", ["Supreme Court", "High Court", "District Court", "Taluk Court"], 0, "Located in New Delhi.", "ಸುಪ್ರೀಂ ಕೋರ್ಟ್."),
                    ("Which mountain range lies along the western coast of South America?", "ದಕ್ಷಿಣ ಅಮೇರಿಕದ ಪಶ್ಚಿಮ ಕರಾವಳಿಯಲ್ಲಿರುವ ಪರ್ವತ ಶ್ರೇಣಿ:", ["Andes Mountains", "Himalayas", "Alps", "Rockies"], 0, "Longest mountain range on land.", "ಆಂಡೀಸ್ ಪರ್ವತಗಳು."),
                    ("Which is the largest river by volume in South America?", "ದಕ್ಷಿಣ ಅಮೇರಿಕದ ಅತಿ ದೊಡ್ಡ ನದಿ ಯಾವುದು?", ["Amazon", "Nile", "Ganga", "Mississippi"], 0, "Flows through Brazil's rainforest.", "ಅಮೆಜಾನ್ ನದಿ."),
                    ("Who is the constitutional head of a State government in India?", "ಭಾರತದಲ್ಲಿ ರಾಜ್ಯ ಸರ್ಕಾರದ ಸಾಂವಿಧಾನಿಕ ಮುಖ್ಯಸ್ಥರು ಯಾರು?", ["Governor", "Prime Minister", "Mayor", "Collector"], 0, "Appointed by the President.", "ರಾಜ್ಯಪಾಲರು."),
                ]
            }
        ]
    },
    {
        "id": "c07_eng",
        "name": "English (SL)",
        "name_kn": "ಇಂಗ್ಲಿಷ್ (English SL)",
        "icon_name": "menu_book",
        "color_hex": "#0EA5E9",
        "order_index": 4,
        "chapters": [
            {
                "id": "c07_eng_ch01",
                "title": "Healthy Life, Avoid Plastics, Ekalavya & Leg Trap",
                "title_kn": "ಘಟಕ 1-4: ಆರೋಗ್ಯಕರ ಜೀವನ, ಪ್ಲಾಸ್ಟಿಕ್ ತ್ಯಜಿಸಿ, ಏಕಲವ್ಯ ಮತ್ತು ಧೈರ್ಯ",
                "recap": "Practice antonyms, suffixes, silent letters, types of sentences, and past tense/articles from Class 7 English Units 1–4.",
                "recap_kn": "ವಿರುದ್ಧ ಪದಗಳು, ಪ್ರತ್ಯಯಗಳು, ಮೌನ ಅಕ್ಷರಗಳು, ವಾಕ್ಯಗಳ ವಿಧಗಳು ಮತ್ತು ಭೂತಕಾಲ/ಉಪಪದಗಳನ್ನು ಅಭ್ಯಾಸ ಮಾಡಿ.",
                "terms": [
                    ("Suffix", "ಪ್ರತ್ಯಯ", "Ending added to a root word: care + less = careless, aware + ness = awareness.", "ಪದದ ಕೊನೆಗೆ ಸೇರುವ ಅಕ್ಷರ ಗುಂಪು."),
                    ("Silent Letter", "ಮೌನ ಅಕ್ಷರ", "Letter written but not spoken: 'k' in knee/knife, 'h' in honest.", "ಉಚ್ಚರಿಸದ ಅಕ್ಷರ.")
                ],
                "formula": "4 Sentence Types: Assertive (.) | Interrogative (?) | Imperative (.) | Exclamatory (!)",
                "formula_kn": "4 ವಾಕ್ಯ ವಿಧಗಳು: ವಿಧಾನಾರ್ಥಕ (.) | ಪ್ರಶ್ನಾರ್ಥಕ (?) | ಆಜ್ಞಾರ್ಥಕ (.) | ಭಾವಸೂಚಕ (!)",
                "widget": "vocab_match",
                "example": ("'How clean the village is!' is an Exclamatory sentence.", "'How clean the village is!' ಎಂಬುದು ಭಾವಸೂಚಕ ವಾಕ್ಯ."),
                "mistake": ("Using 'a' before 'honest' ('an honest' because 'h' is silent).", "'honest' ಮುಂದೆ 'a' ಬಳಸುವುದು (ಸರಿಯಾದದ್ದು 'an honest')."),
                "quiz_seeds": [
                    ("Choose the correct article: He is ___ honest boy.", "ಸರಿಯಾದ ಪದ ಆರಿಸಿ: He is ___ honest boy.", ["an", "a", "the", "two"], 0, "'h' is silent, starts with vowel sound 'o'.", "'h' ಮೌನವಾಗಿದೆ, ಆದ್ದರಿಂದ 'an'."),
                    ("Which word has a silent 'k'?", "ಯಾವ ಪದದಲ್ಲಿ 'k' ಮೌನವಾಗಿದೆ?", ["Knife", "Kite", "King", "Keep"], 0, "Pronounced 'naif'.", "Knife."),
                    ("Why should we avoid single-use plastics?", "ನಾವು ಪ್ಲಾಸ್ಟಿಕ್ ಬಳಕೆಯನ್ನು ಏಕೆ ತ್ಯಜಿಸಬೇಕು?", ["Plastics do not decay and pollute soil & water", "Plastics dissolve in rain", "Plastics help plants grow", "Plastics are food"], 0, "Non-biodegradable pollution.", "ಪ್ಲಾಸ್ಟಿಕ್ ಕೊಳೆಯುವುದಿಲ್ಲ ಮತ್ತು ಪರಿಸರ ಹಾಳುಮಾಡುತ್ತದೆ."),
                    ("Identify the Interrogative sentence:", "ಪ್ರಶ್ನಾರ್ಥಕ (Interrogative) ವಾಕ್ಯವನ್ನು ಗುರುತಿಸಿ:", ["Why did you come late?", "Please sit down.", "What a lovely day!", "I like reading."], 0, "Asks a question and ends with '?'.", "Why did you come late?"),
                    ("Add a suffix to 'aware' to make a noun:", "'aware' ಗೆ ಪ್ರತ್ಯಯ ಸೇರಿಸಿ ನಾಮಪದ ಮಾಡಿ:", ["awareness", "awarely", "awaring", "unaware"], 0, "aware + ness = awareness.", "awareness."),
                ]
            }
        ]
    },
    {
        "id": "c07_kan",
        "name": "Kannada (FL)",
        "name_kn": "ಕನ್ನಡ (ಪ್ರಥಮ ಭಾಷೆ)",
        "icon_name": "translate",
        "color_hex": "#D97706",
        "order_index": 5,
        "chapters": [
            {
                "id": "c07_kan_ch01",
                "title": "ಪುಟ್ಟಜ್ಜಿ ಕತೆ ಹೇಳು, ಸೀನ ಸೆಟ್ಟರು, ಹುತ್ತರಿ ಹಾಡು",
                "title_kn": "ಪುಟ್ಟಜ್ಜಿ ಪುಟ್ಟಜ್ಜಿ ಕತೆ ಹೇಳು, ಸೀನ ಸೆಟ್ಟರು, ಹುತ್ತರಿ ಹಾಡು",
                "recap": "ನಾ. ಡಿಸೋಜ ಅವರ 'ಪುಟ್ಟಜ್ಜಿ ಕತೆ ಹೇಳು' ಪಾಠದ ಕಥಾಸಾರ, ಪಂಜೆ ಮಂಗೇಶರಾವ್ ಅವರ 'ಹುತ್ತರಿ ಹಾಡು' ಹಾಗೂ ಕನ್ನಡ ವ್ಯಾಕರಣ.",
                "recap_kn": "ನಾ. ಡಿಸೋಜ ಅವರ 'ಪುಟ್ಟಜ್ಜಿ ಕತೆ ಹೇಳು' ಪಾಠದ ಕಥಾಸಾರ, ಪಂಜೆ ಮಂಗೇಶರಾವ್ ಅವರ 'ಹುತ್ತರಿ ಹಾಡು' ಹಾಗೂ ಕನ್ನಡ ವ್ಯಾಕರಣ.",
                "terms": [
                    ("ಹುತ್ತರಿ ಹಾಡು", "Huttari Haadu", "ಪಂಜೆ ಮಂಗೇಶರಾವ್ ರಚಿತ ಕೊಡಗಿನ ಸುಗ್ಗಿ ಹಬ್ಬದ ಪದ್ಯ.", "Poem on Kodagu harvest festival by Panje Mangesh Rao."),
                    ("ತತ್ಸಮ - ತದ್ಭವ", "Tatsama - Tadbhava", "ಸಂಸ್ಕೃತದಿಂದ ಕನ್ನಡಕ್ಕೆ ಬಂದ ಪದರೂಪಗಳು (ವರ್ಷ - ವರುಷ).", "Sanskrit loanwords adapted into Kannada.")
                ],
                "formula": "ಕವಿ: ಪಂಜೆ ಮಂಗೇಶರಾವ್ | ಕಥೆಗಾರ: ನಾ. ಡಿಸೋಜ",
                "formula_kn": "ಕವಿ: ಪಂಜೆ ಮಂಗೇಶರಾವ್ | ಕಥೆಗಾರ: ನಾ. ಡಿಸೋಜ",
                "widget": "vocab_match",
                "example": ("'ಪುಟ್ಟಜ್ಜಿ ಪುಟ್ಟಜ್ಜಿ ಕತೆ ಹೇಳು' ಪಾಠದಲ್ಲಿ ಮಕ್ಕಳ ಕಥೆ ಕೇಳುವ ಆಸಕ್ತಿಯನ್ನು ವರ್ಣಿಸಲಾಗಿದೆ.", "Describes children's love for folk stories."),
                "mistake": ("ಸಂಧಿ ಮತ್ತು ತತ್ಸಮ-ತದ್ಭವ ನಿಯಮಗಳನ್ನು ಮರೆಯುವುದು.", "Forgetting Tatsama-Tadbhava pairs."),
                "quiz_seeds": [
                    ("'ಪುಟ್ಟಜ್ಜಿ ಪುಟ್ಟಜ್ಜಿ ಕತೆ ಹೇಳು' ಪಾಠದ ಲೇಖಕರು ಯಾರು?", "Author of 'Puttajji Puttajji Kate Helu'?", ["ನಾ. ಡಿಸೋಜ", "ಕುವೆಂಪು", "ಪಂಜೆ ಮಂಗೇಶರಾವ್", "ಬೇಂದ್ರೆ"], 0, "Na. D'Souza.", "ನಾ. ಡಿಸೋಜ."),
                    ("'ಹುತ್ತರಿ ಹಾಡು' ಪದ್ಯದ ಕವಿ ಯಾರು?", "Poet of 'Huttari Haadu'?", ["ಪಂಜೆ ಮಂಗೇಶರಾವ್", "ಜಿ.ಪಿ. ರಾಜರತ್ನಂ", "ಅಕ್ಬರ್ ಅಲಿ", "ಶಿವಪ್ರಕಾಶ್"], 0, "Panje Mangesh Rao.", "ಪಂಜೆ ಮಂಗೇಶರಾವ್."),
                    ("'ವರ್ಷ' ಪದದ ತದ್ಭವ ರೂಪ ಯಾವುದು?", "Tadbhava of 'Varsha'?", ["ವರುಷ", "ಮಳೆ", "ದಿನ", "ತಿಂಗಳು"], 0, "Varsha -> Varusha.", "ವರುಷ."),
                    ("'ಸ್ವಾತಂತ್ರ್ಯ' ಪದದ ವಿರುದ್ಧ ಪದ:", "Opposite of 'Swatantrya'?", ["ಪಾರತಂತ್ರ್ಯ", "ಸಂತೋಷ", "ಗೌರವ", "ಬಲ"], 0, "Freedom x Dependence.", "ಪಾರತಂತ್ರ್ಯ."),
                    ("ಕೊಡಗು ಜಿಲ್ಲೆಯ ಪ್ರಮುಖ ಸುಗ್ಗಿ ಹಬ್ಬ ಯಾವುದು?", "Major harvest festival of Kodagu?", ["ಹುತ್ತರಿ", "ಓಣಂ", "ಪೊಂಗಲ್", "ಬಿಹು"], 0, "Huttari festival.", "ಹುತ್ತರಿ."),
                ]
            }
        ]
    },
    {
        "id": "c07_hin",
        "name": "Hindi (TL)",
        "name_kn": "ಹಿಂದಿ (ತೃತೀಯ ಭಾಷೆ - Hindi TL)",
        "icon_name": "language",
        "color_hex": "#EC4899",
        "order_index": 6,
        "chapters": [
            {
                "id": "c07_hin_ch01",
                "title": "पढ़ना है जी पढ़ना है, सुनो मेरी कहानी, गिनती (50-70)",
                "title_kn": "ಹಿಂದಿ: ಓದುವ ಮಹತ್ವ, ಪರಿಸರ ಜಾಗೃತಿ ಮತ್ತು ಎಣಿಕೆ (50-70)",
                "recap": "Revise Class 7 Hindi lessons: importance of education ('पढ़ना है जी पढ़ना है'), environment ('सुनो मेरी कहानी'), national symbols, and counting 50–70.",
                "recap_kn": "7ನೇ ತರಗತಿ ಹಿಂದಿ ಪಾಠಗಳು: ಶಿಕ್ಷಣದ ಮಹತ್ವ, ಪರಿಸರ ಜಾಗೃತಿ, ರಾಷ್ಟ್ರೀಯ ಚಿಹ್ನೆಗಳು ಮತ್ತು 50–70 ಎಣಿಕೆ ಕಲಿಯಿರಿ.",
                "terms": [
                    ("गिनती (50-70)", "ಎಣಿಕೆ (50-70)", "पचास (50), साठ (60), सत्तर (70).", "50=पचास, 60=साठ, 70=सत्तर."),
                    ("राष्ट्रीय प्रतीक", "ರಾಷ್ಟ್ರೀಯ ಚಿಹ್ನೆಗಳು", "तिरंगा (Flag), मोर (Peacock), कमल (Lotus), बाघ (Tiger).", "ಭಾರತದ ರಾಷ್ಟ್ರೀಯ ಚಿಹ್ನೆಗಳು.")
                ],
                "formula": "50 = पचास | 60 = साठ | 70 = सत्तर",
                "formula_kn": "50 = पचास | 60 = साठ | 70 = सत्तर",
                "widget": "vocab_match",
                "example": ("भारत का राष्ट्रीय पक्षी मोर है (India's national bird is the Peacock).", "ಭಾರತದ ರಾಷ್ಟ್ರೀಯ ಪಕ್ಷಿ ನವಿಲು (मोर)."),
                "mistake": ("Confusing साठ (60) with सत्तर (70) or पचास (50).", "साठ (60) ಮತ್ತು सत्तर (70) ನಡುವೆ ಗೊಂದಲ ಮಾಡಿಕೊಳ್ಳುವುದು."),
                "quiz_seeds": [
                    ("What is 50 called in Hindi?", "50 ಕ್ಕೆ ಹಿಂದಿಯಲ್ಲಿ ಏನೆನ್ನುತ್ತಾರೆ?", ["पचास (Pachaas)", "साठ (Saath)", "सत्तर (Sattar)", "चालीस (Chaalis)"], 0, "50 = पचास.", "पचास."),
                    ("Which is India's national bird (राष्ट्रीय पक्षी)?", "ಭಾರತದ ರಾಷ್ಟ್ರೀಯ ಪಕ್ಷಿ ಯಾವುದು?", ["मोर (Peacock)", "कबूतर (Pigeon)", "कौआ (Crow)", "तोता (Parrot)"], 0, "Mor (Peacock).", "मोर."),
                    ("What is 60 called in Hindi?", "60 ಕ್ಕೆ ಹಿಂದಿಯಲ್ಲಿ ಏನೆನ್ನುತ್ತಾರೆ?", ["साठ (Saath)", "पचास (Pachaas)", "सत्तर (Sattar)", "तीस (Tees)"], 0, "60 = साठ.", "साठ."),
                    ("What is the main message of 'पढ़ना है जी पढ़ना है'?", "'पढ़ना है जी पढ़ना है' ಪದ್ಯದ ಸಂದೇಶವೇನು?", ["Education helps us grow and succeed", "Stop reading books", "Play only", "Sleep all day"], 0, "Value of learning.", "ಶಿಕ್ಷಣದ ಮಹತ್ವ."),
                    ("What is 70 called in Hindi?", "70 ಕ್ಕೆ ಹಿಂದಿಯಲ್ಲಿ ಏನೆನ್ನುತ್ತಾರೆ?", ["सत्तर (Sattar)", "साठ (Saath)", "पचास (Pachaas)", "अस्सी (Assi)"], 0, "70 = सत्तर.", "सत्तर."),
                ]
            }
        ]
    }
]
