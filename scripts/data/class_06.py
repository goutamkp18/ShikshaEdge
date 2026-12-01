# Verified Karnataka State Board Class 6 Curriculum (2026-27)
# Part 1 Only across all 6 subjects. Preserves existing Class 6 subject IDs (math_6, sci_6, eng_6).

CLASS_META = {
    "class_id": "class_6",
    "grade": 6,
    "bundle_id": "bundle_class_06_v1",
    "version": "1.0.0",
    "schema_version": "2.0",
    "board": "Karnataka State Board (KTBS / DSERT)",
    "academic_year": "2026-27",
    "curriculum_coverage": "Part 1 Only (Partial Annual Syllabus: Maths, Science, Social Science, English TL, Kannada FL, Hindi TL)",
    "minimum_app_version": "2.0.0",
    "sources": [
        {"subject": "Mathematics", "textbook": "6th Kannada Maths Part 1 2026-27.pdf", "part": "Part 1", "chapters": "1-5"},
        {"subject": "Science", "textbook": "6th Kannada Science Part - 1 2026-27.pdf", "part": "Part 1", "chapters": "1-6"},
        {"subject": "Social Science", "textbook": "6th Kannada SS Part 1 2026-27.pdf", "part": "Part 1", "chapters": "1-11"},
        {"subject": "English", "textbook": "6th English TL Part - 1 2026-27.pdf", "part": "Part 1", "chapters": "Units 1-4"},
        {"subject": "Kannada", "textbook": "6th KANNADA FL Part 1 2026-27.pdf", "part": "Part 1", "chapters": "Lessons 1-8"},
        {"subject": "Hindi", "textbook": "6th Hindi TL Part-1 2026-27.pdf", "part": "Part 1", "chapters": "Lessons 1-12"}
    ]
}

SUBJECTS = [
    {
        "id": "math_6",
        "name": "Mathematics",
        "name_kn": "ಗಣಿತ (Mathematics)",
        "icon_name": "calculate",
        "color_hex": "#4F46E5",
        "order_index": 1,
        "chapters": [
            {
                "id": "c06_math_ch01",
                "title": "Patterns in Mathematics",
                "title_kn": "ಗಣಿತದಲ್ಲಿ ವಿನ್ಯಾಸಗಳು (Patterns in Mathematics)",
                "recap": "Mathematics studies patterns in numbers (odd, even, square, triangular numbers) and shapes.",
                "recap_kn": "ಗಣಿತವು ಸಂಖ್ಯೆಗಳಲ್ಲಿ (ಬೆಸ, ಸಮ, ವರ್ಗ, ತ್ರಿಭುಜ ಸಂಖ್ಯೆಗಳು) ಮತ್ತು ಆಕೃತಿಗಳಲ್ಲಿನ ವಿನ್ಯಾಸಗಳನ್ನು ಅಧ್ಯಯನ ಮಾಡುತ್ತದೆ.",
                "terms": [
                    ("Square Numbers", "ವರ್ಗ ಸಂಖ್ಯೆಗಳು", "1, 4, 9, 16, 25... (n × n).", "1, 4, 9, 16, 25..."),
                    ("Triangular Numbers", "ತ್ರಿಭುಜ ಸಂಖ್ಯೆಗಳು", "1, 3, 6, 10, 15... (sum of counting numbers).", "1, 3, 6, 10, 15...")
                ],
                "formula": "Sum of first n odd numbers = n² (e.g., 1+3+5 = 9 = 3²)",
                "formula_kn": "ಮೊದಲ n ಬೆಸ ಸಂಖ್ಯೆಗಳ ಮೊತ್ತ = n² (ಉದಾ: 1+3+5 = 9 = 3²)",
                "widget": "pattern",
                "example": ("1 + 3 + 5 + 7 = 16, which is 4².", "1 + 3 + 5 + 7 = 16, ಅಂದರೆ 4²."),
                "mistake": ("Thinking 1 is not a square number (1 × 1 = 1 is a square number).", "1 ವರ್ಗ ಸಂಖ್ಯೆಯಲ್ಲ ಎಂದು ಭಾವಿಸುವುದು."),
                "quiz_seeds": [
                    ("What is the 5th square number?", "5ನೇ ವರ್ಗ ಸಂಖ್ಯೆ ಯಾವುದು?", ["25", "16", "20", "36"], 0, "5 × 5 = 25.", "5 × 5 = 25."),
                    ("What is 1 + 3 + 5 + 7?", "1 + 3 + 5 + 7 ಎಷ್ಟು?", ["16", "15", "12", "20"], 0, "Sum of first 4 odd numbers = 4².", "ಮೊದಲ 4 ಬೆಸ ಸಂಖ್ಯೆಗಳ ಮೊತ್ತ = 4²."),
                    ("Next triangular number after 1, 3, 6, 10 is:", "1, 3, 6, 10 ನಂತರ ಬರುವ ತ್ರಿಭುಜ ಸಂಖ್ಯೆ:", ["15", "14", "16", "12"], 0, "10 + 5 = 15.", "10 + 5 = 15."),
                    ("Which sequence shows powers of 2?", "2 ರ ಘಾತಗಳನ್ನು ತೋರಿಸುವ ಕ್ರಮ ಯಾವುದು?", ["1, 2, 4, 8, 16", "2, 4, 6, 8, 10", "1, 3, 5, 7, 9", "1, 4, 9, 16"], 0, "Multiply by 2 each step.", "ಪ್ರತಿ ಹಂತದಲ್ಲಿ 2 ರಿಂದ ಗುಣಿಸಿ."),
                    ("Every even number ends with:", "ಪ್ರತಿ ಸಮ ಸಂಖ್ಯೆಯು ಯಾವುದರಿಂದ ಕೊನೆಗೊಳ್ಳುತ್ತದೆ?", ["0, 2, 4, 6, or 8", "1, 3, 5, 7, or 9", "Only 0", "Only 2"], 0, "Divisible by 2.", "2 ರಿಂದ ಭಾಗವಾಗುತ್ತದೆ."),
                ]
            },
            {
                "id": "c06_math_ch02",
                "title": "Lines and Angles",
                "title_kn": "ರೇಖೆಗಳು ಮತ್ತು ಕೋನಗಳು (Lines & Angles)",
                "recap": "Distinguish points, line segments, lines, and rays. Classify angles as acute, right, obtuse, straight, or reflex.",
                "recap_kn": "ಬಿಂದು, ರೇಖಾಖಂಡ, ಸರಳರೇಖೆ ಮತ್ತು ಕಿರಣಗಳ ನಡುವಿನ ವ್ಯತ್ಯಾಸ ಹಾಗೂ ಲಘು, ಲಂಬ, ವಿಶಾಲ, ಸರಳ ಮತ್ತು ಪ್ರತಿಕೋನಗಳನ್ನು ಕಲಿಯಿರಿ.",
                "terms": [
                    ("Line Segment", "ರೇಖಾಖಂಡ", "Has two fixed endpoints.", "ಎರಡು ನಿಶ್ಚಿತ ಅಂತ್ಯಬಿಂದುಗಳನ್ನು ಹೊಂದಿದೆ."),
                    ("Ray", "ಕಿರಣ", "Starts at one point and goes endlessly in one direction.", "ಒಂದು ಬಿಂದುವಿನಿಂದ ಹೊರಟು ಒಂದೇ ದಿಕ್ಕಿನಲ್ಲಿ ಅನಂತವಾಗಿ ಸಾಗುತ್ತದೆ.")
                ],
                "formula": "Straight Angle = 180° | Complete Angle = 360°",
                "formula_kn": "ಸರಳ ಕೋನ = 180° | ಪೂರ್ಣ ಕೋನ = 360°",
                "widget": "shapes",
                "example": ("A sunbeam is like a ray: it starts at the sun and travels outward.", "ಸೂರ್ಯನ ಕಿರಣವು ಒಂದು ಕಿರಣಕ್ಕೆ ಉದಾಹರಣೆಯಾಗಿದೆ."),
                "mistake": ("Confusing a line (no endpoints) with a line segment (2 endpoints).", "ಸರಳರೇಖೆ ಮತ್ತು ರೇಖಾಖಂಡವನ್ನು ಗೊಂದಲ ಮಾಡಿಕೊಳ್ಳುವುದು."),
                "quiz_seeds": [
                    ("How many endpoints does a ray have?", "ಕಿರಣಕ್ಕೆ ಎಷ್ಟು ಅಂತ್ಯಬಿಂದುಗಳಿವೆ?", ["1", "2", "0", "3"], 0, "Starts at 1 point.", "1 ಬಿಂದುವಿನಿಂದ ಪ್ರಾರಂಭವಾಗುತ್ತದೆ."),
                    ("What is the measure of a straight angle?", "ಸರಳ ಕೋನದ ಅಳತೆ ಎಷ್ಟು?", ["180°", "90°", "360°", "45°"], 0, "Forms a straight line.", "ನೇರ ರೇಖೆಯಂತಿರುತ್ತದೆ."),
                    ("An angle of 210° is a:", "210° ಕೋನವು ಒಂದು:", ["Reflex angle", "Obtuse angle", "Acute angle", "Right angle"], 0, "Between 180° and 360°.", "180° ಮತ್ತು 360° ನಡುವೆ ಇದೆ."),
                    ("How many lines can pass through ONE given point?", "ಒಂದು ಬಿಂದುವಿನ ಮೂಲಕ ಎಷ್ಟು ರೇಖೆಗಳನ್ನು ಎಳೆಯಬಹುದು?", ["Infinitely many", "Only 1", "Only 2", "Zero"], 0, "Countless directions.", "ಅನಂತ ರೇಖೆಗಳು."),
                    ("A line segment has:", "ರೇಖಾಖಂಡವು ಹೊಂದಿರುವುದು:", ["Fixed length and 2 endpoints", "No endpoints", "1 endpoint", "Infinite length"], 0, "Measurable length.", "ನಿಶ್ಚಿತ ಉದ್ದ ಮತ್ತು 2 ಅಂತ್ಯಬಿಂದುಗಳು."),
                ]
            },
            {
                "id": "c06_math_ch03",
                "title": "Number Play, Data Handling & Prime Time",
                "title_kn": "ಸಂಖ್ಯಾ ಆಟ, ದತ್ತಾಂಶ ಮತ್ತು ಅವಿಭಾಜ್ಯ ಸಂಖ್ಯೆಗಳು",
                "recap": "Prime numbers have exactly 2 factors (1 and itself). Composite numbers have >2 factors. 1 is neither prime nor composite.",
                "recap_kn": "ಅವಿಭಾಜ್ಯ ಸಂಖ್ಯೆಗಳಿಗೆ ಕೇವಲ 2 ಅಪವರ್ತನಗಳಿವೆ (1 ಮತ್ತು ಅದೇ ಸಂಖ್ಯೆ). 1 ಅವಿಭಾಜ್ಯವೂ ಅಲ್ಲ, ಭಾಜ್ಯವೂ ಅಲ್ಲ.",
                "terms": [
                    ("Prime Number", "ಅವಿಭಾಜ್ಯ ಸಂಖ್ಯೆ", "Number > 1 with only 2 factors: 2, 3, 5, 7, 11...", "2 ಅಪವರ್ತನಗಳನ್ನು ಮಾತ್ರ ಹೊಂದಿರುವ ಸಂಖ್ಯೆ."),
                    ("Composite Number", "ಭಾಜ್ಯ ಸಂಖ್ಯೆ", "Number > 1 with more than 2 factors: 4, 6, 8, 9...", "2 ಕ್ಕಿಂತ ಹೆಚ್ಚು ಅಪವರ್ತನಗಳನ್ನು ಹೊಂದಿರುವ ಸಂಖ್ಯೆ.")
                ],
                "formula": "2 is the ONLY even prime number | 1 is neither prime nor composite",
                "formula_kn": "2 ಒಂದೇ ಸಮ ಅವಿಭಾಜ್ಯ ಸಂಖ್ಯೆ | 1 ಅವಿಭಾಜ್ಯವೂ ಅಲ್ಲ, ಭಾಜ್ಯವೂ ಅಲ್ಲ",
                "widget": "number_line",
                "example": ("13 is prime (factors: 1, 13); 12 is composite (factors: 1, 2, 3, 4, 6, 12).", "13 ಅವಿಭಾಜ್ಯ (1, 13); 12 ಭಾಜ್ಯ (1, 2, 3, 4, 6, 12)."),
                "mistake": ("Thinking 1 is a prime number or that 2 is composite.", "1 ಅನ್ನು ಅವಿಭಾಜ್ಯ ಸಂಖ್ಯೆ ಎಂದು ತಪ್ಪಾಗಿ ಭಾವಿಸುವುದು."),
                "quiz_seeds": [
                    ("Which is the smallest prime number?", "ಅತ್ಯಂತ ಚಿಕ್ಕ ಅವಿಭಾಜ್ಯ ಸಂಖ್ಯೆ ಯಾವುದು?", ["2", "1", "3", "4"], 0, "1 is neither prime nor composite.", "1 ಅವಿಭಾಜ್ಯವಲ್ಲ."),
                    ("Which of these is a prime number?", "ಇವುಗಳಲ್ಲಿ ಅವಿಭಾಜ್ಯ ಸಂಖ್ಯೆ ಯಾವುದು?", ["17", "15", "21", "9"], 0, "17 has only factors 1 and 17.", "17 ಕ್ಕೆ 1 ಮತ್ತು 17 ಮಾತ್ರ ಅಪವರ್ತನಗಳು."),
                    ("Which number is neither prime nor composite?", "ಅವಿಭಾಜ್ಯವೂ ಅಲ್ಲದ, ಭಾಜ್ಯವೂ ಅಲ್ಲದ ಸಂಖ್ಯೆ ಯಾವುದು?", ["1", "2", "3", "4"], 0, "Has only 1 factor.", "ಕೇವಲ 1 ಅಪವರ್ತನ ಹೊಂದಿದೆ."),
                    ("A number divisible by 5 always ends in:", "5 ರಿಂದ ಭಾಗವಾಗುವ ಸಂಖ್ಯೆಯು ಯಾವ ಅಂಕಿಯಿಂದ ಕೊನೆಗೊಳ್ಳುತ್ತದೆ?", ["0 or 5", "2 or 4", "1 or 9", "3 or 7"], 0, "Multiples of 5 end in 0 or 5.", "5 ರ ಮಗ್ಗಿ 0 ಅಥವಾ 5 ರಲ್ಲಿ ಕೊನೆಯಾಗುತ್ತದೆ."),
                    ("What is the HCF (GCD) of 12 and 18?", "12 ಮತ್ತು 18 ರ ಮ.ಸಾ.ಅ (HCF) ಎಷ್ಟು?", ["6", "3", "12", "36"], 0, "Largest common factor of 12 and 18.", "12 ಮತ್ತು 18 ರ ಅತಿ ದೊಡ್ಡ ಸಾಮಾನ್ಯ ಅಪವರ್ತನ."),
                ]
            }
        ]
    },
    {
        "id": "sci_6",
        "name": "Science",
        "name_kn": "ವಿಜ್ಞಾನ (Science)",
        "icon_name": "science",
        "color_hex": "#16A34A",
        "order_index": 2,
        "chapters": [
            {
                "id": "c06_sci_ch01",
                "title": "Diversity in the Living World",
                "title_kn": "ಜೀವಜಗತ್ತಿನಲ್ಲಿ ವೈವಿಧ್ಯತೆ (Diversity in Living World)",
                "recap": "Plants differ by stem/leaf venation (reticulate vs parallel) and root type (tap vs fibrous). Animals adapt to terrestrial and aquatic habitats.",
                "recap_kn": "ಸಸ್ಯಗಳು ಎಲೆಯ ಸಿರೆವಿನ್ಯಾಸ (ಜಾಲ ಮತ್ತು ಸಮಾನಾಂತರ) ಹಾಗೂ ಬೇರಿನ ವಿಧಗಳಿಂದ ಭಿನ್ನವಾಗಿವೆ. ಪ್ರಾಣಿಗಳು ನೆಲ ಮತ್ತು ಜಲ ವಾಸಸ್ಥಾನಕ್ಕೆ ಹೊಂದಿಕೊಳ್ಳುತ್ತವೆ.",
                "terms": [
                    ("Reticulate Venation", "ಜಾಲ ಸಿರೆವಿನ್ಯಾಸ", "Net-like veins in dicot leaves (Mango, Hibiscus) with tap roots.", "ದ್ವಿದಳ ಸಸ್ಯಗಳ ಎಲೆಗಳಲ್ಲಿ ಬಲೆಯಂತಹ ಸಿರೆಗಳು."),
                    ("Parallel Venation", "ಸಮಾನಾಂತರ ಸಿರೆವಿನ್ಯಾಸ", "Parallel veins in monocot leaves (Grass, Banana) with fibrous roots.", "ಏಕದಳ ಸಸ್ಯಗಳ ಎಲೆಗಳಲ್ಲಿ ಸಮಾನಾಂತರ ಸಿರೆಗಳು.")
                ],
                "formula": "Tap Root <-> Reticulate Venation | Fibrous Root <-> Parallel Venation",
                "formula_kn": "ತಾಯಿಬೇರು <-> ಜಾಲ ಸಿರೆವಿನ್ಯಾಸ | ತಂತುಬೇರು <-> ಸಮಾನಾಂತರ ಸಿರೆವಿನ್ಯಾಸ",
                "widget": "plant_parts",
                "example": ("A camel has long legs and humps to survive desert heat and sand.", "ಒಂಟೆಯು ಮರುಭೂಮಿಯಲ್ಲಿ ಬದುಕಲು ಉದ್ದನೆಯ ಕಾಲು ಮತ್ತು ಡುಬ್ಬವನ್ನು ಹೊಂದಿದೆ."),
                "mistake": ("Thinking cacti have no leaves (their spines are modified leaves to save water).", "ಪಾಪಾಸುಕಳ್ಳಿಗೆ ಎಲೆಗಳಿಲ್ಲ ಎಂದು ಭಾವಿಸುವುದು (ಮುಳ್ಳುಗಳೇ ಎಲೆಗಳು)."),
                "quiz_seeds": [
                    ("Plants with parallel leaf venation usually have:", "ಸಮಾನಾಂತರ ಸಿರೆವಿನ್ಯಾಸವಿರುವ ಸಸ್ಯಗಳು ಸಾಮಾನ್ಯವಾಗಿ ಹೊಂದಿರುವ ಬೇರು:", ["Fibrous roots", "Tap roots", "No roots", "Aerial roots only"], 0, "Monocots have parallel veins + fibrous roots.", "ತಂತುಬೇರುಗಳು."),
                    ("Which adaptation helps desert cacti reduce water loss?", "ಮರುಭೂಮಿಯ ಪಾಪಾಸುಕಳ್ಳಿಯಲ್ಲಿ ನೀರಿನ ನಷ್ಟ ತಡೆಯುವ ರಚನೆ ಯಾವುದು?", ["Spines instead of broad leaves", "Broad thin leaves", "Floating stems", "Gills"], 0, "Spines reduce transpiration.", "ಮುಳ್ಳುಗಳು."),
                    ("Streamlined body shape helps fish to:", "ಮೀನಿನ ದೋಣಿಯಂತಹ ದೇಹದ ಆಕಾರವು ಯಾವುದಕ್ಕೆ ಸಹಾಯ ಮಾಡುತ್ತದೆ?", ["Swim easily in water", "Fly in air", "Climb trees", "Walk on sand"], 0, "Reduces water resistance.", "ನೀರಿನಲ್ಲಿ ಸುಲಭವಾಗಿ ಈಜಲು."),
                    ("Which is an example of a dicot plant?", "ದ್ವಿದಳ ಸಸ್ಯಕ್ಕೆ ಉದಾಹರಣೆ ಯಾವುದು?", ["Pea / Mango", "Maize", "Grass", "Wheat"], 0, "Two cotyledons + tap root.", "ಬಟಾಣಿ / ಮಾವು."),
                    ("The natural surroundings where an organism lives is its:", "ಜೀವಿಯು ವಾಸಿಸುವ ನೈಸರ್ಗಿಕ ಪರಿಸರವನ್ನು ಏನೆನ್ನುತ್ತಾರೆ?", ["Habitat", "Skeleton", "Venation", "Magnet"], 0, "Home of an organism.", "ವಾಸಸ್ಥಾನ."),
                ]
            },
            {
                "id": "c06_sci_ch02",
                "title": "Mindful Eating: Nutrients & Balanced Diet",
                "title_kn": "ಮನದುಂಬಿದ ಊಟ: ಸ್ವಸ್ಥ ಶರೀರಕ್ಕೆ ಸೋಪಾನ (Mindful Eating)",
                "recap": "Food contains Carbohydrates, Proteins, Fats, Vitamins, Minerals, and Dietary Fibre. Lack of nutrients causes deficiency diseases.",
                "recap_kn": "ಆಹಾರದಲ್ಲಿ ಕಾರ್ಬೋಹೈಡ್ರೇಟ್, ಪ್ರೋಟೀನ್, ಕೊಬ್ಬು, ವಿಟಮಿನ್, ಖನಿಜಗಳು ಮತ್ತು ನಾರು ಇವೆ. ಪೋಷಕಾಂಶಗಳ ಕೊರತೆಯಿಂದ ಕೊರತೆ ರೋಗಗಳು ಬರುತ್ತವೆ.",
                "terms": [
                    ("Carbohydrates & Fats", "ಕಾರ್ಬೋಹೈಡ್ರೇಟ್ ಮತ್ತು ಕೊಬ್ಬು", "Energy-giving nutrients.", "ಶಕ್ತಿ ನೀಡುವ ಪೋಷಕಾಂಶಗಳು."),
                    ("Proteins", "ಪ್ರೋಟೀನ್‌ಗಳು", "Body-building nutrients for growth and repair.", "ದೇಹ ಬೆಳವಣಿಗೆ ಮತ್ತು ದುರಸ್ತಿಗೆ ಸಹಾಯಕ."),
                    ("Deficiency Disease", "ಕೊರತೆ ರೋಗ", "Scurvy (Vit C), Goitre (Iodine), Anaemia (Iron).", "ಸ್ಕರ್ವಿ (ವಿಟ್ ಸಿ), ಗಾಯಿಟರ್ (ಅಯೋಡಿನ್), ರಕ್ತಹೀನತೆ (ಕಬ್ಬಿಣ).")
                ],
                "formula": "Starch + Iodine -> Blue-Black Colour",
                "formula_kn": "ಪಿಷ್ಟ (Starch) + ಅಯೋಡಿನ್ -> ನೀಲಿ-ಕಪ್ಪು ಬಣ್ಣ",
                "widget": "classify",
                "example": ("Vitamin C in lemons and amla prevents bleeding gums (Scurvy).", "ನಿಂಬೆ ಮತ್ತು ನೆಲ್ಲಿಕಾಯಿಯಲ್ಲಿರುವ ವಿಟಮಿನ್ ಸಿ ಸ್ಕರ್ವಿ ರೋಗವನ್ನು ತಡೆಯುತ್ತದೆ."),
                "mistake": ("Thinking all fats are bad or skipping roughage (dietary fibre).", "ನಾರಿನಾಂಶದ (Roughage) ಮಹತ್ವವನ್ನು ನಿರ್ಲಕ್ಷಿಸುವುದು."),
                "quiz_seeds": [
                    ("Which nutrient is tested using iodine solution turning blue-black?", "ಅಯೋಡಿನ್ ದ್ರಾವಣದಿಂದ ನೀಲಿ-ಕಪ್ಪು ಬಣ್ಣಕ್ಕೆ ತಿರುಗುವ ಮೂಲಕ ಪರೀಕ್ಷಿಸುವ ಪೋಷಕಾಂಶ:", ["Starch (Carbohydrate)", "Protein", "Fat", "Vitamin C"], 0, "Potato/rice turn blue-black with iodine.", "ಪಿಷ್ಟ (Starch)."),
                    ("Deficiency of Vitamin C causes:", "ವಿಟಮಿನ್ ಸಿ ಕೊರತೆಯಿಂದ ಉಂಟಾಗುವ ರೋಗ:", ["Scurvy", "Rickets", "Goitre", "Beriberi"], 0, "Bleeding gums.", "ಸ್ಕರ್ವಿ."),
                    ("Which mineral deficiency causes Goitre (swollen neck)?", "ಯಾವ ಖನಿಜದ ಕೊರತೆಯಿಂದ ಗಾಯಿಟರ್ (ಗಳಗಂಡ) ಬರುತ್ತದೆ?", ["Iodine", "Calcium", "Iron", "Sodium"], 0, "Found in iodised salt.", "ಅಯೋಡಿನ್."),
                    ("Which nutrients are called body-building foods?", "ದೇಹ ನಿರ್ಮಾಣ ಮಾಡುವ ಪೋಷಕಾಂಶಗಳು ಯಾವುವು?", ["Proteins", "Fats", "Sugars", "Water"], 0, "Pulses, eggs, milk.", "ಪ್ರೋಟೀನ್‌ಗಳು."),
                    ("Dietary fibre (roughage) helps our body:", "ಆಹಾರದಲ್ಲಿನ ನಾರಿನಾಂಶ (Roughage) ದೇಹಕ್ಕೆ ಹೇಗೆ ಸಹಾಯ ಮಾಡುತ್ತದೆ?", ["Get rid of undigested food", "Store fat", "Build bones only", "Change blood colour"], 0, "Aids smooth digestion.", "ಜೀರ್ಣಕ್ರಿಯೆಗೆ ಸಹಾಯ ಮಾಡುತ್ತದೆ."),
                ]
            },
            {
                "id": "c06_sci_ch03",
                "title": "Exploring Magnets, Measurement & Materials",
                "title_kn": "ಕಾಂತಗಳ ಅನ್ವೇಷಣೆ, ಉದ್ದದ ಅಳತೆ ಮತ್ತು ಸಾಮಗ್ರಿಗಳು",
                "recap": "Magnets attract iron, nickel, and cobalt; opposite poles attract, like poles repel. SI unit of length is metre (m). Materials vary by transparency and solubility.",
                "recap_kn": "ಕಾಂತವು ಕಬ್ಬಿಣ, ನಿಕಲ್, ಕೋಬಾಲ್ಟ್ ಆಕರ್ಷಿಸುತ್ತದೆ; ವಿರುದ್ಧ ಧ್ರುವಗಳು ಆಕರ್ಷಿಸುತ್ತವೆ, ಸಜಾತೀಯ ಧ್ರುವಗಳು ವಿಕರ್ಷಿಸುತ್ತವೆ. ಉದ್ದದ SI ಘಟಕ ಮೀಟರ್.",
                "terms": [
                    ("Magnetic Materials", "ಕಾಂತೀಯ ವಸ್ತುಗಳು", "Iron, Nickel, Cobalt.", "ಕಬ್ಬಿಣ, ನಿಕಲ್, ಕೋಬಾಲ್ಟ್."),
                    ("SI Unit of Length", "ಉದ್ದದ SI ಘಟಕ", "Metre (m) = 100 cm = 1000 mm.", "ಮೀಟರ್ (m) = 100 ಸೆಂ.ಮೀ = 1000 ಮಿ.ಮೀ.")
                ],
                "formula": "North + South -> Attract | North + North -> Repel",
                "formula_kn": "ಉತ್ತರ + ದಕ್ಷಿಣ -> ಆಕರ್ಷಣೆ | ಉತ್ತರ + ಉತ್ತರ -> ವಿಕರ್ಷಣೆ",
                "widget": "compass",
                "example": ("A freely suspended bar magnet always aligns in the North-South direction.", "ಸ್ವತಂತ್ರವಾಗಿ ತೂಗುಹಾಕಿದ ದಂಡಕಾಂತ ಯಾವಾಗಲೂ ಉತ್ತರ-ದಕ್ಷಿಣ ದಿಕ್ಕಿನಲ್ಲಿ ನಿಲ್ಲುತ್ತದೆ."),
                "mistake": ("Thinking all metals (like copper or aluminium) are attracted by magnets.", "ಎಲ್ಲಾ ಲೋಹಗಳೂ ಕಾಂತಕ್ಕೆ ಆಕರ್ಷಿತವಾಗುತ್ತವೆ ಎಂದು ಭಾವಿಸುವುದು."),
                "quiz_seeds": [
                    ("Which material is magnetic?", "ಕಾಂತೀಯ ವಸ್ತು ಯಾವುದು?", ["Iron nail", "Plastic spoon", "Wood block", "Glass cup"], 0, "Iron is strongly magnetic.", "ಕಬ್ಬಿಣದ ಮೊಳೆ."),
                    ("Like poles of two magnets (North & North):", "ಎರಡು ಕಾಂತಗಳ ಸಜಾತೀಯ ಧ್ರುವಗಳು (ಉತ್ತರ ಮತ್ತು ಉತ್ತರ):", ["Repel each other", "Attract each other", "Melt", "Disappear"], 0, "Like poles push away.", "ವಿಕರ್ಷಿಸುತ್ತವೆ."),
                    ("What is the standard SI unit of length?", "ಉದ್ದದ ಪ್ರಮಾಣಿತ SI ಘಟಕ ಯಾವುದು?", ["Metre", "Foot", "Cubit", "Handspan"], 0, "Used worldwide.", "ಮೀಟರ್."),
                    ("Glass through which we can see clearly is:", "ನಾವು ಸ್ಪಷ್ಟವಾಗಿ ನೋಡಬಹುದಾದ ಗಾಜು:", ["Transparent", "Opaque", "Translucent", "Magnetic"], 0, "Allows light to pass completely.", "ಪಾರದರ್ಶಕ."),
                    ("Which substance dissolves completely in water?", "ನೀರಿನಲ್ಲಿ ಸಂಪೂರ್ಣವಾಗಿ ಕರಗುವ ವಸ್ತು ಯಾವುದು?", ["Sugar", "Sand", "Chalk powder", "Sawdust"], 0, "Forms a clear solution.", "ಸಕ್ಕರೆ."),
                ]
            }
        ]
    },
    {
        "id": "c06_ss",
        "name": "Social Science",
        "name_kn": "ಸಮಾಜ ವಿಜ್ಞಾನ (Social Science)",
        "icon_name": "public",
        "color_hex": "#0284C7",
        "order_index": 3,
        "chapters": [
            {
                "id": "c06_ss_ch01",
                "title": "History: Early Societies, Vedic Age & Karnataka",
                "title_kn": "ಇತಿಹಾಸ: ಆರಂಭಿಕ ಸಮಾಜ, ನಮ್ಮ ಕರ್ನಾಟಕ ಮತ್ತು ವೇದ ಕಾಲ",
                "recap": "History studies the past using archaeological and literary sources. Learn about early humans, Karnataka's heritage, Vedic culture, and rise of Buddhism & Jainism.",
                "recap_kn": "ಇತಿಹಾಸವು ಪುರಾತತ್ವ ಮತ್ತು ಸಾಹಿತ್ಯ ಆಧಾರಗಳಿಂದ ಭೂತಕಾಲವನ್ನು ತಿಳಿಸುತ್ತದೆ. ಆರಂಭಿಕ ಮಾನವ, ಕರ್ನಾಟಕ, ವೇದ ಕಾಲ ಮತ್ತು ಹೊಸ ಧರ್ಮಗಳ ಉದಯವನ್ನು ಕಲಿಯಿರಿ.",
                "terms": [
                    ("Archaeology", "ಪುರಾತತ್ವ ಶಾಸ್ತ್ರ", "Study of past tools, pottery, monuments, and inscriptions.", "ಹಳೆಯ ಉಪಕರಣ, ಶಾಸನ ಮತ್ತು ಸ್ಮಾರಕಗಳ ಅಧ್ಯಯನ."),
                    ("Vedas", "ವೇದಗಳು", "Rigveda, Yajurveda, Samaveda, Atharvaveda.", "ಋಗ್ವೇದ, ಯಜುರ್ವೇದ, ಸಾಮವೇದ, ಅಥರ್ವವೇದ.")
                ],
                "formula": "Historical Sources = Literary Sources + Archaeological Sources",
                "formula_kn": "ಇತಿಹಾಸದ ಆಧಾರಗಳು = ಸಾಹಿತ್ಯ ಆಧಾರಗಳು + ಪುರಾತತ್ವ ಆಧಾರಗಳು",
                "widget": "timeline",
                "example": ("Ashoka's edicts found in Karnataka (like Maski) are key archaeological sources.", "ಕರ್ನಾಟಕದ ಮಸ್ಕಿಯಲ್ಲಿ ದೊರೆತ ಅಶೋಕನ ಶಾಸನಗಳು ಪ್ರಮುಖ ಪುರಾತತ್ವ ಆಧಾರಗಳಾಗಿವೆ."),
                "mistake": ("Confusing prehistory (no written records) with history (written records exist).", "ಇತಿಹಾಸಪೂರ್ವ ಕಾಲ ಮತ್ತು ಇತಿಹಾಸ ಕಾಲವನ್ನು ಗೊಂದಲ ಮಾಡಿಕೊಳ್ಳುವುದು."),
                "quiz_seeds": [
                    ("Which is the oldest Veda?", "ಅತ್ಯಂತ ಹಳೆಯ ವೇದ ಯಾವುದು?", ["Rigveda", "Samaveda", "Yajurveda", "Atharvaveda"], 0, "First of the four Vedas.", "ಋಗ್ವೇದ."),
                    ("Who founded Buddhism?", "ಬೌದ್ಧ ಧರ್ಮವನ್ನು ಸ್ಥಾಪಿಸಿದವರು ಯಾರು?", ["Gautama Buddha", "Vardhamana Mahavira", "Ashoka", "Chanakya"], 0, "Preached the Middle Path.", "ಗೌತಮ ಬುದ್ಧ."),
                    ("Coins, pottery, and inscriptions are:", "ನಾಣ್ಯಗಳು, ಮಡಿಕೆಗಳು ಮತ್ತು ಶಾಸನಗಳು:", ["Archaeological sources", "Modern news", "Weather reports", "Fiction"], 0, "Material remains from the past.", "ಪುರಾತತ್ವ ಆಧಾರಗಳು."),
                    ("Who was the 24th Tirthankara of Jainism?", "ಜೈನ ಧರ್ಮದ 24ನೇ ತೀರ್ಥಂಕರರು ಯಾರು?", ["Vardhamana Mahavira", "Buddha", "Kautilya", "Harsha"], 0, "Preached Ahimsa (non-violence).", "ವರ್ಧಮಾನ ಮಹಾವೀರ."),
                    ("The Badami Chalukyas and Kadambas ruled in:", "ಬಾದಾಮಿ ಚಾಲುಕ್ಯರು ಮತ್ತು ಕದಂಬರು ಎಲ್ಲಿ ಆಳ್ವಿಕೆ ನಡೆಸಿದರು?", ["Ancient Karnataka", "Japan", "Egypt", "Europe"], 0, "Famous dynasties of Karnataka.", "ಪ್ರಾಚೀನ ಕರ್ನಾಟಕ."),
                ]
            },
            {
                "id": "c06_ss_ch02",
                "title": "Civics & Geography: Constitution, Globe & Maps",
                "title_kn": "ಪೌರನೀತಿ ಮತ್ತು ಭೂಗೋಳ: ನಮ್ಮ ಸಂವಿಧಾನ, ಗ್ಲೋಬ್ ಮತ್ತು ನಕ್ಷೆಗಳು",
                "recap": "The Constitution is the supreme law of India (came into force 26 Jan 1950). Globes model Earth; maps use scale, symbols, and directions.",
                "recap_kn": "ಭಾರತದ ಸಂವಿಧಾನವು 1950 ಜನವರಿ 26 ರಂದು ಜಾರಿಗೆ ಬಂದಿತು. ಗ್ಲೋಬ್ ಭೂಮಿಯ ಮಾದರಿ; ನಕ್ಷೆಗಳು ಅಳತೆ, ಸಂಕೇತ ಮತ್ತು ದಿಕ್ಕುಗಳನ್ನು ಬಳಸುತ್ತವೆ.",
                "terms": [
                    ("Constitution", "ಸಂವಿಧಾನ", "Fundamental law of our country; Dr. B.R. Ambedkar chaired Drafting Committee.", "ದೇಶದ ಮೂಲ ಕಾನೂನು; ಡಾ. ಬಿ.ಆರ್. ಅಂಬೇಡ್ಕರ್ ಕರಡು ಸಮಿತಿ ಅಧ್ಯಕ್ಷರು."),
                    ("Globe", "ಗ್ಲೋಬ್ (ಭೂಗೋಳ)", "True 3D miniature model of the Earth.", "ಭೂಮಿಯ ನಿಖರ 3D ಮಾದರಿ.")
                ],
                "formula": "Republic Day: 26 Jan 1950 | Democracy = Government by the People",
                "formula_kn": "ಗಣರಾಜ್ಯೋತ್ಸವ: ಜನವರಿ 26, 1950 | ಪ್ರಜಾಪ್ರಭುತ್ವ = ಜನರ ಆಡಳಿತ",
                "widget": "compass",
                "example": ("Physical maps show mountains and rivers, while political maps show states and capitals.", "ಭೌತಿಕ ನಕ್ಷೆಗಳು ಪರ್ವತ-ನದಿಗಳನ್ನು, ರಾಜಕೀಯ ನಕ್ಷೆಗಳು ರಾಜ್ಯ-ರಾಜಧಾನಿಗಳನ್ನು ತೋರಿಸುತ್ತವೆ."),
                "mistake": ("Confusing Independence Day (15 Aug) with Republic Day (26 Jan).", "ಸ್ವಾತಂತ್ರ್ಯ ದಿನ ಮತ್ತು ಗಣರಾಜ್ಯೋತ್ಸವದ ದಿನಾಂಕವನ್ನು ಗೊಂದಲ ಮಾಡಿಕೊಳ್ಳುವುದು."),
                "quiz_seeds": [
                    ("Who was the Chairman of the Drafting Committee of India's Constitution?", "ಭಾರತದ ಸಂವಿಧಾನ ಕರಡು ಸಮಿತಿಯ ಅಧ್ಯಕ್ಷರು ಯಾರು?", ["Dr. B.R. Ambedkar", "Mahatma Gandhi", "Subhas Chandra Bose", "Sardar Patel"], 0, "Architect of the Indian Constitution.", "ಡಾ. ಬಿ.ಆರ್. ಅಂಬೇಡ್ಕರ್."),
                    ("When did the Constitution of India come into force?", "ಭಾರತದ ಸಂವಿಧಾನ ಯಾವಾಗ ಜಾರಿಗೆ ಬಂದಿತು?", ["26 January 1950", "15 August 1947", "2 October 1948", "1 November 1956"], 0, "Celebrated as Republic Day.", "26 ಜನವರಿ 1950."),
                    ("What is a true 3D model of the Earth called?", "ಭೂಮಿಯ ನಿಖರ 3D ಮಾದರಿಯನ್ನು ಏನೆನ್ನುತ್ತಾರೆ?", ["Globe", "Atlas", "Compass", "Sketch"], 0, "Spherical model.", "ಗ್ಲೋಬ್."),
                    ("Which map shows countries, states, and capitals?", "ದೇಶಗಳು, ರಾಜ್ಯಗಳು ಮತ್ತು ರಾಜಧಾನಿಗಳನ್ನು ತೋರಿಸುವ ನಕ್ಷೆ:", ["Political map", "Physical map", "Weather map", "Road sketch"], 0, "Shows boundaries.", "ರಾಜಕೀಯ ನಕ್ಷೆ."),
                    ("In a democracy, who chooses the government?", "ಪ್ರಜಾಪ್ರಭುತ್ವದಲ್ಲಿ ಸರ್ಕಾರವನ್ನು ಯಾರು ಆರಿಸುತ್ತಾರೆ?", ["The citizens (voters)", "Kings", "Army only", "Foreign rulers"], 0, "Government of the people, by the people.", "ಪ್ರಜೆಗಳು."),
                ]
            }
        ]
    },
    {
        "id": "eng_6",
        "name": "English (TL)",
        "name_kn": "ಇಂಗ್ಲಿಷ್ (English TL)",
        "icon_name": "menu_book",
        "color_hex": "#0EA5E9",
        "order_index": 4,
        "chapters": [
            {
                "id": "c06_eng_ch01",
                "title": "Units 1-4: Vegetable Shop, Haldi, Birds & Charity",
                "title_kn": "ಘಟಕ 1-4: ತರಕಾರಿ ಅಂಗಡಿ, ಹಲ್ದಿ ಸಾಹಸ, ಪಕ್ಷಿಗಳು ಮತ್ತು ದಾನ",
                "recap": "Build everyday English vocabulary, reading comprehension, kindness/charity values, and simple sentences.",
                "recap_kn": "ದಿನನಿತ್ಯದ ಇಂಗ್ಲಿಷ್ ಪದಸಂಪತ್ತು, ಓದುವ ಕೌಶಲ್ಯ, ದಯೆ-ದಾನದ ಮೌಲ್ಯಗಳು ಮತ್ತು ಸರಳ ವಾಕ್ಯಗಳನ್ನು ಕಲಿಯಿರಿ.",
                "terms": [
                    ("Vegetables & Water", "ತರಕಾರಿ ಮತ್ತು ನೀರು", "Tomato, brinjal, carrot, fresh water.", "ದಿನನಿತ್ಯದ ಪದಗಳು."),
                    ("Charity", "ದಾನ / ಸಹಾಯ", "Helping the needy willingly without expecting return.", "ಅಗತ್ಯವಿರುವವರಿಗೆ ನಿಸ್ವಾರ್ಥವಾಗಿ ಸಹಾಯ ಮಾಡುವುದು.")
                ],
                "formula": "Subject + Verb + Object (e.g., 'Haldi saw a giraffe.')",
                "formula_kn": "ಕರ್ತೃ + ಕ್ರಿಯಾಪದ + ಕರ್ಮ ('Haldi saw a giraffe.')",
                "widget": "vocab_match",
                "example": ("'Save water, save life.' -> Water is precious for every living being.", "'ನೀರು ಉಳಿಸಿ, ಜೀವ ಉಳಿಸಿ.'"),
                "mistake": ("Forgetting question marks (?) at the end of questions.", "ಪ್ರಶ್ನಾರ್ಥಕ ವಾಕ್ಯಗಳ ಕೊನೆಯಲ್ಲಿ '?' ಹಾಕಲು ಮರೆಯುವುದು."),
                "quiz_seeds": [
                    ("In 'Haldi's Adventure', which animal did Haldi meet on her way to school?", "'Haldi's Adventure' ಪಾಠದಲ್ಲಿ ಹಲ್ದಿ ಶಾಲೆಗೆ ಹೋಗುವಾಗ ಯಾವ ಪ್ರಾಣಿಯನ್ನು ಭೇಟಿಯಾದಳು?", ["A giraffe", "A lion", "A whale", "An eagle"], 0, "A tall animal wearing glasses!", "ಜಿರಾಫೆ."),
                    ("Which sentence ends with a question mark?", "ಪ್ರಶ್ನಾರ್ಥಕ ಚಿಹ್ನೆಯಿಂದ ಕೊನೆಗೊಳ್ಳುವ ವಾಕ್ಯ ಯಾವುದು?", ["Where are you going?", "I am going home.", "Close the door.", "What a nice flower!"], 0, "Asks a question.", "ಪ್ರಶ್ನೆ ಕೇಳುತ್ತದೆ."),
                    ("What does 'charity' mean?", "'charity' ಎಂದರೆ ಏನು?", ["Helping people in need", "Keeping everything for self", "Arguing", "Wasting food"], 0, "Kindness and giving.", "ದಾನ / ಸಹಾಯ."),
                    ("Which is a vegetable?", "ತರಕಾರಿ ಯಾವುದು?", ["Brinjal", "Chair", "Pencil", "Cloud"], 0, "Sold in a vegetable shop.", "ಬದನೆಕಾಯಿ."),
                    ("Opposite of 'kind' is:", "'kind' ನ ವಿರುದ್ಧ ಪದ:", ["unkind / cruel", "gentle", "good", "sweet"], 0, "Prefix un- makes opposite.", "unkind / cruel."),
                ]
            }
        ]
    },
    {
        "id": "c06_kan",
        "name": "Kannada (FL)",
        "name_kn": "ಕನ್ನಡ (ಪ್ರಥಮ ಭಾಷೆ)",
        "icon_name": "translate",
        "color_hex": "#D97706",
        "order_index": 5,
        "chapters": [
            {
                "id": "c06_kan_ch01",
                "title": "ದೊಡ್ಡವರ ದಾರಿ, ಡಾ. ರಾಜ್‌ಕುಮಾರ್ ಮತ್ತು ಬೇಸಿಗೆ",
                "title_kn": "ದೊಡ್ಡವರ ದಾರಿ, ಗಂಧರ್ವಸೇನ, ಡಾ. ರಾಜ್‌ಕುಮಾರ್ ಮತ್ತು ಬೇಸಿಗೆ",
                "recap": "ಹಿರಿಯರ ಆದರ್ಶ ಮಾರ್ಗ ('ದೊಡ್ಡವರ ದಾರಿ'), ವರನಟ ಡಾ. ರಾಜ್‌ಕುಮಾರ್ ಅವರ ಸರಳತೆ ಮತ್ತು ಕಲಾ ಸೇವೆ, ಹಾಗೂ ಬಿ.ಆರ್. ಲಕ್ಷ್ಮಣರಾವ್ ಅವರ 'ಬೇಸಿಗೆ' ಪದ್ಯ.",
                "recap_kn": "ಹಿರಿಯರ ಆದರ್ಶ ಮಾರ್ಗ ('ದೊಡ್ಡವರ ದಾರಿ'), ವರನಟ ಡಾ. ರಾಜ್‌ಕುಮಾರ್ ಅವರ ಸರಳತೆ ಮತ್ತು ಕಲಾ ಸೇವೆ, ಹಾಗೂ ಬಿ.ಆರ್. ಲಕ್ಷ್ಮಣರಾವ್ ಅವರ 'ಬೇಸಿಗೆ' ಪದ್ಯ.",
                "terms": [
                    ("ಡಾ. ರಾಜ್‌ಕುಮಾರ್", "Dr. Rajkumar", "ಕನ್ನಡದ ಮೇರು ನಟ, ದಾದಾಸಾಹೇಬ್ ಫಾಲ್ಕೆ ಪ್ರಶಸ್ತಿ ಪುರಸ್ಕೃತರು.", "Legendary Kannada actor & Dadasaheb Phalke awardee."),
                    ("ಆದರ್ಶ", "Ideal", "ಎಲ್ಲರೂ ಅನುಸರಿಸಬೇಕಾದ ಉತ್ತಮ ಗುಣ.", "Good value worth following.")
                ],
                "formula": "ಸತ್ಯ, ಸರಳತೆ ಮತ್ತು ಕಲಾಸೇವೆ = ಡಾ. ರಾಜ್‌ಕುಮಾರ್ ಜೀವನ ಸಂದೇಶ",
                "formula_kn": "ಸತ್ಯ, ಸರಳತೆ ಮತ್ತು ಕಲಾಸೇವೆ = ಡಾ. ರಾಜ್‌ಕುಮಾರ್ ಜೀವನ ಸಂದೇಶ",
                "widget": "vocab_match",
                "example": ("ಡಾ. ರಾಜ್‌ಕುಮಾರ್ ಅವರು ತಮ್ಮ ಅಭಿಮಾನಿಗಳನ್ನು 'ಅಭಿಮಾನಿ ದೇವರುಗಳು' ಎಂದು ಕರೆಯುತ್ತಿದ್ದರು.", "Dr. Rajkumar affectionately called his fans 'Abhimani Devarugalu'."),
                "mistake": ("ಪದಗಳ ಅರ್ಥ ಮತ್ತು ವಿರುದ್ಧ ಪದಗಳನ್ನು ತಪ್ಪಾಗಿ ಬರೆಯುವುದು.", "Confusing synonyms and antonyms."),
                "quiz_seeds": [
                    ("ಡಾ. ರಾಜ್‌ಕುಮಾರ್ ಅವರಿಗೆ ಸಂದ ಅತ್ಯುನ್ನತ ಚಲನಚಿತ್ರ ಪ್ರಶಸ್ತಿ ಯಾವುದು?", "Highest film award received by Dr. Rajkumar?", ["ದಾದಾಸಾಹೇಬ್ ಫಾಲ್ಕೆ ಪ್ರಶಸ್ತಿ", "ನೊಬೆಲ್ ಪ್ರಶಸ್ತಿ", "ಆಸ್ಕರ್", "ಬುಕರ್ ಪ್ರಶಸ್ತಿ"], 0, "Dadasaheb Phalke Award.", "ದಾದಾಸಾಹೇಬ್ ಫಾಲ್ಕೆ ಪ್ರಶಸ್ತಿ."),
                    ("'ಬೇಸಿಗೆ' ಪದ್ಯವನ್ನು ಬರೆದ ಕವಿ ಯಾರು?", "Poet of 'Besige'?", ["ಬಿ.ಆರ್. ಲಕ್ಷ್ಮಣರಾವ್", "ಕುವೆಂಪು", "ಪಂಪ", "ರನ್ನ"], 0, "B.R. Lakshmana Rao.", "ಬಿ.ಆರ್. ಲಕ್ಷ್ಮಣರಾವ್."),
                    ("'ದೊಡ್ಡವರ ದಾರಿ' ಪಾಠದ ಮುಖ್ಯ ನೀತಿ ಏನು?", "Moral of 'Doddavara Dari'?", ["ಹಿರಿಯರ ಸದ್ಗುಣಗಳನ್ನು ಅನುಸರಿಸುವುದು", "ಕೋಪಗೊಳ್ಳುವುದು", "ಸುಳ್ಳು ಹೇಳುವುದು", "ಸೋಮಾರಿತನ"], 0, "Following noble examples.", "ಹಿರಿಯರ ಸದ್ಗುಣಗಳನ್ನು ಅನುಸರಿಸುವುದು."),
                    ("'ಬೇಸಿಗೆ' ಪದದ ವಿರುದ್ಧ ಋತು ಯಾವುದು?", "Opposite season to 'Besige' (Summer)?", ["ಚಳಿಗಾಲ", "ಹಗಲು", "ರಾತ್ರಿ", "ಸಂಜೆ"], 0, "Summer x Winter.", "ಚಳಿಗಾಲ."),
                    ("'ಕನ್ನಡ' ಪದದಲ್ಲಿರುವ ಒತ್ತಕ್ಷರ ಯಾವುದು?", "Which ottakshara is in 'ಕನ್ನಡ'?", ["ನ್ + ನ (ನ್ನ)", "ಕ್ + ಕ", "ಡ್ + ಡ", "ಮ್ + ಮ"], 0, "Double 'na'.", "ನ್ನ ಒತ್ತಕ್ಷರ."),
                ]
            }
        ]
    },
    {
        "id": "c06_hin",
        "name": "Hindi (TL)",
        "name_kn": "ಹಿಂದಿ (ತೃತೀಯ ಭಾಷೆ - Hindi TL)",
        "icon_name": "language",
        "color_hex": "#EC4899",
        "order_index": 6,
        "chapters": [
            {
                "id": "c06_hin_ch01",
                "title": "वर्णमाला, मात्राएँ, संयुक्ताक्षर और गिनती (1-20)",
                "title_kn": "ಹಿಂದಿ ವರ್ಣಮಾಲೆ, ಮಾತ್ರೆಗಳು ಮತ್ತು ಎಣಿಕೆ (1-20)",
                "recap": "Revise Hindi Swar (vowels अ-अः), Vyanjan (consonants क-ज्ञ), Matras (vowel signs), and counting 1 to 20 (एक से बीस).",
                "recap_kn": "ಹಿಂದಿ ಸ್ವರಗಳು (अ-अः), ವ್ಯಂಜನಗಳು (क-ज्ञ), ಮಾತ್ರಾ ಚಿಹ್ನೆಗಳು ಮತ್ತು 1 ರಿಂದ 20 ರವರೆಗೆ ಹಿಂದಿ ಎಣಿಕೆ (एक से बीस) ಕಲಿಯಿರಿ.",
                "terms": [
                    ("स्वर (Swar)", "ಸ್ವರಗಳು", "अ, आ, इ, ई, उ, ऊ, ऋ, ए, ऐ, ओ, औ (11 vowels).", "ಹಿಂದಿ ಸ್ವರಗಳು."),
                    ("गिनती (Counting)", "ಎಣಿಕೆ", "एक(1), दो(2), तीन(3)... दस(10)... बीस(20).", "1 ರಿಂದ 20 ರವರೆಗೆ ಹಿಂದಿ ಸಂಖ್ಯೆಗಳು.")
                ],
                "formula": "व्यंजन + स्वर की मात्रा = अक्षर (उदा: क + ा = का, क + ि = कि)",
                "formula_kn": "ವ್ಯಂಜನ + ಸ್ವರ ಮಾತ್ರೆ = ಅಕ್ಷರ (ಉದಾ: क + ा = का)",
                "widget": "vocab_match",
                "example": ("15 in Hindi is 'पंद्रह' (Pandrah) and 20 is 'बीस' (Bees).", "15 ಕ್ಕೆ ಹಿಂದಿಯಲ್ಲಿ 'पंद्रह' ಮತ್ತು 20 ಕ್ಕೆ 'बीस' ಎನ್ನುತ್ತಾರೆ."),
                "mistake": ("Confusing छोटी इ की मात्रा (ि - left side) with बड़ी ई की मात्रा (ी - right side).", "ಚಿಕ್ಕ 'ಇ' ಮಾತ್ರೆ (ि) ಮತ್ತು ದೊಡ್ಡ 'ಈ' ಮಾತ್ರೆ (ी) ನಡುವೆ ಗೊಂದಲ ಮಾಡಿಕೊಳ್ಳುವುದು."),
                "quiz_seeds": [
                    ("Which Hindi word means 10?", "10 ಕ್ಕೆ ಹಿಂದಿಯಲ್ಲಿ ಏನೆನ್ನುತ್ತಾರೆ?", ["दस (Das)", "पाँच (Paanch)", "बीस (Bees)", "दो (Do)"], 0, "एक से दस.", "दस (Das)."),
                    ("How do you write 'कि' by joining क and इ matra?", "'क' ಮತ್ತು 'इ' ಮಾತ್ರೆ ಸೇರಿಸಿದಾಗ ಬರುವ ಅಕ್ಷರ:", ["कि", "की", "का", "कु"], 0, "Chhoti 'i' matra goes on the left.", "ि ಎಡಭಾಗಕ್ಕೆ ಬರುತ್ತದೆ."),
                    ("Which Hindi word means 20?", "20 ಕ್ಕೆ ಹಿಂದಿಯಲ್ಲಿ ಏನೆನ್ನುತ್ತಾರೆ?", ["बीस (Bees)", "दस (Das)", "पंद्रह (Pandrah)", "पाँच (Paanch)"], 0, "End of गिनती 1-20.", "बीस (Bees)."),
                    ("In 'मैं, हम, तू, तुम, आप', which word shows highest respect?", "'मैं, हम, तू, तुम, आप' ಇವುಗಳಲ್ಲಿ ಗೌರವ ಸೂಚಿಸುವ ಪದ ಯಾವುದು?", ["आप (Aap)", "तू (Tu)", "मैं (Main)", "वह (Vah)"], 0, "Used for elders and teachers.", "आप (Aap)."),
                    ("Which is a Hindi vowel (स्वर)?", "ಹಿಂದಿ ಸ್ವರ (Swar) ಯಾವುದು?", ["अ", "क", "म", "र"], 0, "First letter of Swar.", "अ."),
                ]
            }
        ]
    }
]
