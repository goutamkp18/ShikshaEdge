# Verified Karnataka State Board Class 5 Curriculum (2026-27)
# Part 1 Only across all 4 subjects.

CLASS_META = {
    "class_id": "class_5",
    "grade": 5,
    "bundle_id": "bundle_class_05_v1",
    "version": "1.0.0",
    "schema_version": "2.0",
    "board": "Karnataka State Board (KTBS / DSERT)",
    "academic_year": "2026-27",
    "curriculum_coverage": "Part 1 Only (Partial Annual Syllabus: Mathematics, EVS, English SL, Kannada FL)",
    "minimum_app_version": "2.0.0",
    "sources": [
        {"subject": "Mathematics", "textbook": "5th Kannada Maths  Part-1 2026-27.pdf", "part": "Part 1", "chapters": "1-10"},
        {"subject": "Environmental Studies", "textbook": "5th Kannada EVS  Part-1 2026-27.pdf", "part": "Part 1", "chapters": "1-8"},
        {"subject": "English", "textbook": "5th English SL Part - 1 2026-27.pdf", "part": "Part 1", "chapters": "Units 1-4"},
        {"subject": "Kannada", "textbook": "5th KANNADA FL Part 1 2026-27.pdf", "part": "Part 1", "chapters": "Lessons 1-8 + Supplementary"}
    ]
}

SUBJECTS = [
    {
        "id": "c05_math",
        "name": "Mathematics",
        "name_kn": "ಗಣಿತ (Mathematics)",
        "icon_name": "calculate",
        "color_hex": "#4F46E5",
        "order_index": 1,
        "chapters": [
            {
                "id": "c05_math_ch01",
                "title": "5-Digit Numbers, Addition & Subtraction",
                "title_kn": "5-ಅಂಕಿಯ ಸಂಖ್ಯೆಗಳು, ಸಂಕಲನ ಮತ್ತು ವ್ಯವಕಲನ",
                "recap": "5-digit numbers range from 10,000 to 99,999 using Ten-Thousands place.",
                "recap_kn": "5-ಅಂಕಿಯ ಸಂಖ್ಯೆಗಳು ಹತ್ತು ಸಾವಿರ ಸ್ಥಾನವನ್ನು ಬಳಸಿ 10,000 ರಿಂದ 99,999 ರವರೆಗೆ ಇರುತ್ತವೆ.",
                "terms": [
                    ("Ten Thousand", "ಹತ್ತು ಸಾವಿರ", "10,000 = 10 × 1,000.", "10,000 = 10 × 1,000."),
                    ("Smallest 5-Digit", "ಚಿಕ್ಕ 5-ಅಂಕಿ ಸಂಖ್ಯೆ", "10,000.", "10,000.")
                ],
                "formula": "9,999 + 1 = 10,000",
                "formula_kn": "9,999 + 1 = 10,000",
                "widget": "place_value",
                "example": ("34,562 = 30,000 + 4,000 + 500 + 60 + 2.", "34,562 = 30,000 + 4,000 + 500 + 60 + 2."),
                "mistake": ("Misplacing commas in the Indian system (10,000 not 100,00).", "ಭಾರತೀಯ ಸಂಖ್ಯಾ ಪದ್ಧತಿಯಲ್ಲಿ ಕಾಮಾ (,) ತಪ್ಪಾಗಿ ಹಾಕುವುದು."),
                "quiz_seeds": [
                    ("What is the smallest 5-digit number?", "ಅತಿ ಚಿಕ್ಕ 5-ಅಂಕಿಯ ಸಂಖ್ಯೆ ಯಾವುದು?", ["10,000", "99,999", "1,000", "10,001"], 0, "Comes right after 9,999.", "9,999 ರ ನಂತರ ಬರುತ್ತದೆ."),
                    ("Place value of 6 in 64,120:", "64,120 ರಲ್ಲಿ 6 ರ ಸ್ಥಾನಬೆಲೆ:", ["60,000", "6,000", "600", "60"], 0, "6 is in Ten-Thousands place.", "6 ಹತ್ತು ಸಾವಿರದ ಸ್ಥಾನದಲ್ಲಿದೆ."),
                    ("What is 25,000 + 15,000?", "25,000 + 15,000 ಎಷ್ಟು?", ["40,000", "30,000", "35,000", "45,000"], 0, "25 + 15 = 40 thousands.", "25 + 15 = 40 ಸಾವಿರ."),
                    ("What is 50,000 - 10,000?", "50,000 - 10,000 ಎಷ್ಟು?", ["40,000", "60,000", "30,000", "49,000"], 0, "50 - 10 = 40 thousands.", "50 - 10 = 40 ಸಾವಿರ."),
                    ("Largest 5-digit number:", "ಅತಿ ದೊಡ್ಡ 5-ಅಂಕಿಯ ಸಂಖ್ಯೆ:", ["99,999", "90,000", "10,000", "99,990"], 0, "Five 9s.", "ಐದು 9 ಗಳು."),
                ]
            },
            {
                "id": "c05_math_ch02",
                "title": "Factors and Multiples",
                "title_kn": "ಅಪವರ್ತನಗಳು ಮತ್ತು ಅಪವರ್ತ್ಯಗಳು (Factors & Multiples)",
                "recap": "A factor divides a number exactly with 0 remainder. A multiple is obtained by multiplying a number by 1, 2, 3...",
                "recap_kn": "ಅಪವರ್ತನವು ಸಂಖ್ಯೆಯನ್ನು ಶೇಷವಿಲ್ಲದೆ ಭಾಗಿಸುತ್ತದೆ. ಅಪವರ್ತ್ಯವು ಸಂಖ್ಯೆಯನ್ನು 1, 2, 3... ರಿಂದ ಗುಣಿಸಿದಾಗ ಸಿಗುತ್ತದೆ.",
                "terms": [
                    ("Factor", "ಅಪವರ್ತನ", "Exact divisor of a number (1 and the number itself are always factors).", "ಸಂಖ್ಯೆಯನ್ನು ಪೂರ್ಣವಾಗಿ ಭಾಗಿಸುವ ಸಂಖ್ಯೆ."),
                    ("Multiple", "ಅಪವರ್ತ್ಯ", "Product of the number and any counting number.", "ಸಂಖ್ಯೆಯ ಮಗ್ಗಿಯಲ್ಲಿ ಬರುವ ಸಂಖ್ಯೆ.")
                ],
                "formula": "Factors of 12: 1, 2, 3, 4, 6, 12 | Multiples of 5: 5, 10, 15, 20...",
                "formula_kn": "12 ರ ಅಪವರ್ತನಗಳು: 1, 2, 3, 4, 6, 12 | 5 ರ ಅಪವರ್ತ್ಯಗಳು: 5, 10, 15, 20...",
                "widget": "mult_grid",
                "example": ("6 is a factor of 18 because 18 ÷ 6 = 3 (remainder 0).", "18 ÷ 6 = 3 (ಶೇಷ 0) ಆದ್ದರಿಂದ 6 ಎಂಬುದು 18 ರ ಅಪವರ್ತನವಾಗಿದೆ."),
                "mistake": ("Confusing factors (finite, <= number) with multiples (infinite, >= number).", "ಅಪವರ್ತನ ಮತ್ತು ಅಪವರ್ತ್ಯಗಳ ನಡುವೆ ಗೊಂದಲ ಮಾಡಿಕೊಳ್ಳುವುದು."),
                "quiz_seeds": [
                    ("Which number is a factor of EVERY number?", "ಪ್ರತಿ ಸಂಖ್ಯೆಯ ಅಪವರ್ತನವಾಗಿರುವ ಸಂಖ್ಯೆ ಯಾವುದು?", ["1", "0", "2", "10"], 0, "Every number is divisible by 1.", "ಪ್ರತಿ ಸಂಖ್ಯೆಯೂ 1 ರಿಂದ ಭಾಗವಾಗುತ್ತದೆ."),
                    ("Which is a multiple of 7?", "7 ರ ಅಪವರ್ತ್ಯ ಯಾವುದು?", ["21", "15", "20", "25"], 0, "7 × 3 = 21.", "7 × 3 = 21."),
                    ("How many factors does 6 have?", "6 ಕ್ಕೆ ಎಷ್ಟು ಅಪವರ್ತನಗಳಿವೆ?", ["4 (1, 2, 3, 6)", "2", "3", "6"], 0, "1, 2, 3, 6 divide 6.", "1, 2, 3, 6."),
                    ("Is 4 a factor of 15?", "4 ಎಂಬುದು 15 ರ ಅಪವರ್ತನವೇ?", ["No", "Yes", "Sometimes", "Only with 0"], 0, "15 ÷ 4 leaves remainder 3.", "15 ÷ 4 ರಲ್ಲಿ ಶೇಷ 3 ಉಳಿಯುತ್ತದೆ."),
                    ("What is the smallest multiple of 9?", "9 ರ ಅತ್ಯಂತ ಚಿಕ್ಕ ಅಪವರ್ತ್ಯ ಯಾವುದು?", ["9", "1", "0", "18"], 0, "9 × 1 = 9.", "9 × 1 = 9."),
                ]
            },
            {
                "id": "c05_math_ch03",
                "title": "Fractions (Comparison & Equivalence)",
                "title_kn": "ಭಿನ್ನರಾಶಿಗಳು (Fractions)",
                "recap": "Equivalent fractions have the same value (1/2 = 2/4 = 3/6). Like fractions have the same denominator.",
                "recap_kn": "ಸಮಾನ ಭಿನ್ನರಾಶಿಗಳು ಒಂದೇ ಮೌಲ್ಯ ಹೊಂದಿರುತ್ತವೆ (1/2 = 2/4 = 3/6). ಸಜಾತೀಯ ಭಿನ್ನರಾಶಿಗಳಿಗೆ ಒಂದೇ ಛೇದವಿರುತ್ತದೆ.",
                "terms": [
                    ("Equivalent Fractions", "ಸಮಾನ ಭಿನ್ನರಾಶಿಗಳು", "Fractions representing the same portion.", "ಒಂದೇ ಪ್ರಮಾಣವನ್ನು ತೋರಿಸುವ ಭಿನ್ನರಾಶಿಗಳು."),
                    ("Like Fractions", "ಸಜಾತೀಯ ಭಿನ್ನರಾಶಿಗಳು", "Fractions with the same denominator.", "ಒಂದೇ ಛೇದವಿರುವ ಭಿನ್ನರಾಶಿಗಳು.")
                ],
                "formula": "1/2 = (1×2)/(2×2) = 2/4",
                "formula_kn": "1/2 = (1×2)/(2×2) = 2/4",
                "widget": "fraction",
                "example": ("2/5 + 1/5 = (2+1)/5 = 3/5.", "2/5 + 1/5 = (2+1)/5 = 3/5."),
                "mistake": ("Adding denominators together: 1/5 + 2/5 is 3/5, NOT 3/10.", "ಛೇದಗಳನ್ನು ಕೂಡುವುದು: 1/5 + 2/5 = 3/5, 3/10 ಅಲ್ಲ."),
                "quiz_seeds": [
                    ("What is 1/5 + 2/5?", "1/5 + 2/5 ಎಷ್ಟು?", ["3/5", "3/10", "2/5", "1/5"], 0, "Add numerators, keep denominator 5.", "ಅಂಶಗಳನ್ನು ಕೂಡಿ, ಛೇದ 5 ಹಾಗೆಯೇ ಇಡಿ."),
                    ("Which fraction is greater: 3/7 or 5/7?", "ಯಾವ ಭಿನ್ನರಾಶಿ ದೊಡ್ಡದು: 3/7 ಅಥವಾ 5/7?", ["5/7", "3/7", "Equal", "None"], 0, "With same denominator, larger numerator is greater.", "ಒಂದೇ ಛೇದ ಇದ್ದಾಗ ದೊಡ್ಡ ಅಂಶವೇ ದೊಡ್ಡದು."),
                    ("Which is equivalent to 1/3?", "1/3 ಕ್ಕೆ ಸಮನಾದ ಭಿನ್ನರಾಶಿ ಯಾವುದು?", ["2/6", "2/3", "1/6", "3/6"], 0, "Multiply numerator & denominator by 2.", "ಅಂಶ ಮತ್ತು ಛೇದವನ್ನು 2 ರಿಂದ ಗುಣಿಸಿ."),
                    ("What is 5/8 - 2/8?", "5/8 - 2/8 ಎಷ್ಟು?", ["3/8", "3/0", "7/8", "2/8"], 0, "5 - 2 = 3 over 8.", "5 - 2 = 3, ಛೇದ 8."),
                    ("A fraction with numerator < denominator is a:", "ಅಂಶವು ಛೇದಕ್ಕಿಂತ ಚಿಕ್ಕದಾಗಿದ್ದರೆ ಅದು:", ["Proper fraction", "Improper fraction", "Whole number", "Zero"], 0, "Less than 1 whole.", "ಸಮ ಭಿನ್ನರಾಶಿ."),
                ]
            },
            {
                "id": "c05_math_ch04",
                "title": "Angles & Circles",
                "title_kn": "ಕೋನಗಳು ಮತ್ತು ವೃತ್ತಗಳು (Angles & Circles)",
                "recap": "Angles are measured in degrees (°): Right angle = 90°, Acute < 90°, Obtuse > 90° and < 180°.",
                "recap_kn": "ಕೋನಗಳನ್ನು ಡಿಗ್ರಿಗಳಲ್ಲಿ (°) ಅಳೆಯುತ್ತಾರೆ: ಲಂಬಕೋನ = 90°, ಲಘುಕೋನ < 90°, ವಿಶಾಲಕೋನ > 90° ಮತ್ತು < 180°.",
                "terms": [
                    ("Right Angle", "ಲಂಬಕೋನ", "Exact 90° corner (like a book corner).", "ನಿಖರವಾಗಿ 90° ಕೋನ."),
                    ("Acute Angle", "ಲಘುಕೋನ", "Angle less than 90°.", "90° ಗಿಂತ ಕಡಿಮೆ ಕೋನ."),
                    ("Obtuse Angle", "ವಿಶಾಲಕೋನ", "Angle between 90° and 180°.", "90° ಮತ್ತು 180° ನಡುವಿನ ಕೋನ.")
                ],
                "formula": "Right = 90° | Straight = 180° | Diameter = 2 × Radius",
                "formula_kn": "ಲಂಬಕೋನ = 90° | ಸರಳಕೋನ = 180° | ವ್ಯಾಸ = 2 × ತ್ರಿಜ್ಯ",
                "widget": "shapes",
                "example": ("At 3 o'clock, clock hands form a 90° right angle.", "3 ಗಂಟೆಗೆ ಗಡಿಯಾರದ ಮುಳ್ಳುಗಳು 90° ಲಂಬಕೋನವನ್ನು ಉಂಟುಮಾಡುತ್ತವೆ."),
                "mistake": ("Reading the wrong scale on a protractor.", "ಕೋನಮಾಪಕದಲ್ಲಿ ತಪ್ಪು ಸ್ಕೇಲ್ ಓದುವುದು."),
                "quiz_seeds": [
                    ("What is the measure of a right angle?", "ಲಂಬಕೋನದ ಅಳತೆ ಎಷ್ಟು?", ["90°", "45°", "180°", "60°"], 0, "A square corner is 90°.", "ಚೌಕದ ಮೂಲೆ 90°."),
                    ("An angle of 45° is called:", "45° ಕೋನವನ್ನು ಏನೆಂದು ಕರೆಯುತ್ತಾರೆ?", ["Acute angle", "Obtuse angle", "Right angle", "Straight angle"], 0, "45° is less than 90°.", "45° ಎಂಬುದು 90° ಗಿಂತ ಕಡಿಮೆ."),
                    ("An angle of 120° is called:", "120° ಕೋನವನ್ನು ಏನೆಂದು ಕರೆಯುತ್ತಾರೆ?", ["Obtuse angle", "Acute angle", "Right angle", "Zero angle"], 0, "Between 90° and 180°.", "90° ಮತ್ತು 180° ನಡುವೆ ಇದೆ."),
                    ("Which instrument measures angles?", "ಕೋನಗಳನ್ನು ಅಳೆಯುವ ಸಾಧನ ಯಾವುದು?", ["Protractor", "Scale", "Compass", "Divider"], 0, "D-shaped geometry tool.", "ಕೋನಮಾಪಕ."),
                    ("At 6 o'clock, clock hands form a:", "6 ಗಂಟೆಗೆ ಗಡಿಯಾರದ ಮುಳ್ಳುಗಳು ಯಾವ ಕೋನ ಮಾಡುತ್ತವೆ?", ["180° Straight angle", "90° Right angle", "45° Acute angle", "0°"], 0, "Hands point in exact opposite directions.", "ಮುಳ್ಳುಗಳು ನೇರ ವಿರುದ್ಧ ದಿಕ್ಕಿನಲ್ಲಿರುತ್ತವೆ."),
                ]
            },
            {
                "id": "c05_math_ch05",
                "title": "Length, Perimeter, Area & Data Handling",
                "title_kn": "ಉದ್ದ, ಸುತ್ತಳತೆ, ವಿಸ್ತೀರ್ಣ ಮತ್ತು ಅಂಕಿ ಅಂಶಗಳು",
                "recap": "Convert length units (1 km = 1000 m, 1 m = 100 cm), compute perimeter/area, and interpret bar graphs.",
                "recap_kn": "ಉದ್ದದ ಘಟಕ ಪರಿವರ್ತನೆ (1 ಕಿ.ಮೀ = 1000 ಮೀ), ಸುತ್ತಳತೆ/ವಿಸ್ತೀರ್ಣ ಮತ್ತು ಸ್ತಂಭ ನಕ್ಷೆಗಳನ್ನು ಓದುವುದನ್ನು ಕಲಿಯಿರಿ.",
                "terms": [
                    ("Kilometre (km)", "ಕಿಲೋಮೀಟರ್", "1 km = 1000 m (for road distances).", "1 ಕಿ.ಮೀ = 1000 ಮೀ."),
                    ("Bar Graph", "ಸ್ತಂಭ ನಕ್ಷೆ", "Rectangular bars showing data counts.", "ದತ್ತಾಂಶ ತೋರಿಸುವ ಸ್ತಂಭಗಳು.")
                ],
                "formula": "1 km = 1000 m | Area of Rectangle = Length × Breadth",
                "formula_kn": "1 ಕಿ.ಮೀ = 1000 ಮೀ | ಆಯತದ ವಿಸ್ತೀರ್ಣ = ಉದ್ದ × ಅಗಲ",
                "widget": "bar_chart",
                "example": ("3 km = 3 × 1000 = 3,000 m.", "3 ಕಿ.ಮೀ = 3 × 1000 = 3,000 ಮೀ."),
                "mistake": ("Multiplying length and breadth to find perimeter instead of adding.", "ಸುತ್ತಳತೆಗೆ ಉದ್ದ ಮತ್ತು ಅಗಲವನ್ನು ಗುಣಿಸುವುದು."),
                "quiz_seeds": [
                    ("How many metres are in 2 km?", "2 ಕಿ.ಮೀ ನಲ್ಲಿ ಎಷ್ಟು ಮೀಟರ್‌ಗಳಿವೆ?", ["2,000 m", "200 m", "20 m", "20,000 m"], 0, "1 km = 1000 m.", "1 ಕಿ.ಮೀ = 1000 ಮೀ."),
                    ("Area of a rectangle 8 cm long and 5 cm wide:", "8 ಸೆಂ.ಮೀ ಉದ್ದ ಮತ್ತು 5 ಸೆಂ.ಮೀ ಅಗಲದ ಆಯತದ ವಿಸ್ತೀರ್ಣ:", ["40 sq. cm", "26 sq. cm", "13 sq. cm", "80 sq. cm"], 0, "8 × 5 = 40.", "8 × 5 = 40."),
                    ("Perimeter of a square of side 9 m:", "9 ಮೀ ಬದಿಯ ಚೌಕದ ಸುತ್ತಳತೆ:", ["36 m", "81 m", "18 m", "27 m"], 0, "4 × 9 = 36.", "4 × 9 = 36."),
                    ("Which unit measures distance between two cities?", "ಎರಡು ನಗರಗಳ ನಡುವಿನ ದೂರವನ್ನು ಯಾವ ಘಟಕದಲ್ಲಿ ಅಳೆಯುತ್ತಾರೆ?", ["Kilometre (km)", "Centimetre (cm)", "Millimetre (mm)", "Gram (g)"], 0, "Large distances use km.", "ದೊಡ್ಡ ದೂರಗಳಿಗೆ ಕಿ.ಮೀ ಬಳಸುತ್ತಾರೆ."),
                    ("In a bar graph, the tallest bar shows:", "ಸ್ತಂಭ ನಕ್ಷೆಯಲ್ಲಿ ಅತಿ ಎತ್ತರದ ಸ್ತಂಭ ಏನನ್ನು ತೋರಿಸುತ್ತದೆ?", ["The highest value", "The lowest value", "Zero", "Error"], 0, "Height = value.", "ಎತ್ತರ = ಅತಿ ಹೆಚ್ಚು ಮೌಲ್ಯ."),
                ]
            }
        ]
    },
    {
        "id": "c05_evs",
        "name": "Environmental Studies",
        "name_kn": "ಪರಿಸರ ಅಧ್ಯಯನ (EVS)",
        "icon_name": "eco",
        "color_hex": "#16A34A",
        "order_index": 2,
        "chapters": [
            {
                "id": "c05_evs_ch01",
                "title": "Living World & Natural Resources",
                "title_kn": "ಜೀವ ಪ್ರಪಂಚ ಮತ್ತು ನೈಸರ್ಗಿಕ ಸಂಪನ್ಮೂಲಗಳು",
                "recap": "Living things breathe, grow, eat, and reproduce. Renewable resources (sun, wind) refill naturally; non-renewable (coal, petrol) are limited.",
                "recap_kn": "ಜೀವಿಗಳು ಉಸಿರಾಡುತ್ತವೆ, ಬೆಳೆಯುತ್ತವೆ ಮತ್ತು ಸಂತಾನೋತ್ಪತ್ತಿ ಮಾಡುತ್ತವೆ. ಸೌರ, ಗಾಳಿ ನವೀಕರಿಸಬಹುದಾದ ಸಂಪನ್ಮೂಲಗಳು; ಕಲ್ಲಿದ್ದಲು, ಪೆಟ್ರೋಲ್ ಸೀಮಿತ.",
                "terms": [
                    ("Stomata", "ಪತ್ರರಂಧ್ರ", "Tiny pores on leaves used by plants to breathe.", "ಸಸ್ಯಗಳು ಉಸಿರಾಡಲು ಬಳಸುವ ಎಲೆಗಳ ರಂಧ್ರಗಳು."),
                    ("Renewable Resource", "ನವೀಕರಿಸಬಹುದಾದ ಸಂಪನ್ಮೂಲ", "Sunlight, wind, water.", "ಸೂರ್ಯನ ಬೆಳಕು, ಗಾಳಿ, ನೀರು.")
                ],
                "formula": "Plants breathe through Stomata | Humans breathe through Lungs",
                "formula_kn": "ಸಸ್ಯಗಳ ಉಸಿರಾಟ: ಪತ್ರರಂಧ್ರ | ಮನುಷ್ಯರ ಉಸಿರಾಟ: ಶ್ವಾಸಕೋಶ",
                "widget": "plant_parts",
                "example": ("Solar panels use sunlight, a clean renewable resource.", "ಸೌರ ಫಲಕಗಳು ಸ್ವಚ್ಛ ನವೀಕರಿಸಬಹುದಾದ ಸೂರ್ಯನ ಶಕ್ತಿಯನ್ನು ಬಳಸುತ್ತವೆ."),
                "mistake": ("Thinking plants do not breathe because they don't move.", "ಸಸ್ಯಗಳು ಚಲಿಸುವುದಿಲ್ಲವಾದ್ದರಿಂದ ಉಸಿರಾಡುವುದಿಲ್ಲ ಎಂದು ಭಾವಿಸುವುದು."),
                "quiz_seeds": [
                    ("Through which tiny pores do plant leaves breathe?", "ಸಸ್ಯದ ಎಲೆಗಳು ಯಾವ ರಂಧ್ರಗಳ ಮೂಲಕ ಉಸಿರಾಡುತ್ತವೆ?", ["Stomata", "Roots", "Bark", "Seeds"], 0, "Tiny openings on leaf underside.", "ಪತ್ರರಂಧ್ರಗಳು."),
                    ("Which gas do living things take in during breathing?", "ಉಸಿರಾಟದಲ್ಲಿ ಜೀವಿಗಳು ಒಳಗೆ ತೆಗೆದುಕೊಳ್ಳುವ ಅನಿಲ ಯಾವುದು?", ["Oxygen", "Carbon dioxide", "Nitrogen", "Smoke"], 0, "Essential for life.", "ಆಮ್ಲಜನಕ."),
                    ("Which is a renewable natural resource?", "ನವೀಕರಿಸಬಹುದಾದ ನೈಸರ್ಗಿಕ ಸಂಪನ್ಮೂಲ ಯಾವುದು?", ["Sunlight", "Coal", "Petrol", "Diesel"], 0, "Never runs out.", "ಸೂರ್ಯನ ಬೆಳಕು."),
                    ("Why should we save petrol and coal?", "ನಾವು ಪೆಟ್ರೋಲ್ ಮತ್ತು ಕಲ್ಲಿದ್ದಲನ್ನು ಏಕೆ ಉಳಿಸಬೇಕು?", ["They are limited and non-renewable", "They are unlimited", "They grow on trees", "They are free"], 0, "Take millions of years to form.", "ಅವು ಸೀಮಿತ ಸಂಪನ್ಮೂಲಗಳು."),
                    ("Which is a non-living thing?", "ನಿರ್ಜೀವ ವಸ್ತು ಯಾವುದು?", ["Rock", "Mango tree", "Dog", "Bird"], 0, "Does not grow or breathe.", "ಕಲ್ಲು."),
                ]
            },
            {
                "id": "c05_evs_ch02",
                "title": "Family, Community & Games",
                "title_kn": "ಕುಟುಂಬ, ಸಮುದಾಯ ಮತ್ತು ಸಮುದಾಯ ಕ್ರೀಡೆಗಳು",
                "recap": "Nuclear and joint families care for members. Community helpers and traditional team games build cooperation and health.",
                "recap_kn": "ವಿಭಕ್ತ ಮತ್ತು ಅವಿಭಕ್ತ ಕುಟುಂಬಗಳು ಪರಸ್ಪರ ಕಾಳಜಿ ವಹಿಸುತ್ತವೆ. ಸಮುದಾಯ ಮತ್ತು ಕ್ರೀಡೆಗಳು ಸಹಕಾರ ಹಾಗೂ ಆರೋಗ್ಯವನ್ನು ಬೆಳೆಸುತ್ತವೆ.",
                "terms": [
                    ("Joint Family", "ಅವಿಭಕ್ತ ಕುಟುಂಬ", "Grandparents, parents, uncles, aunts, and children living together.", "ಅಜ್ಜ-ಅಜ್ಜಿ, ತಂದೆ-ತಾಯಿ, ಚಿಕ್ಕಪ್ಪ-ಚಿಕ್ಕಮ್ಮ ಒಟ್ಟಿಗೆ ವಾಸಿಸುವುದು."),
                    ("Team Spirit", "ತಂಡದ ಮನೋಭಾವ", "Playing fairly and cooperating with teammates.", "ನ್ಯಾಯವಾಗಿ ಆಡುವುದು ಮತ್ತು ಸಹಕಾರ ನೀಡುವುದು.")
                ],
                "formula": "Healthy Community = Cooperation + Mutual Respect + Cleanliness",
                "formula_kn": "ಆರೋಗ್ಯಕರ ಸಮುದಾಯ = ಸಹಕಾರ + ಪರಸ್ಪರ ಗೌರವ + ಸ್ವಚ್ಛತೆ",
                "widget": "classify",
                "example": ("Kabaddi and Kho-Kho are traditional Indian team games.", "ಕಬಡ್ಡಿ ಮತ್ತು ಖೋ-ಖೋ ಭಾರತದ ಸಾಂಪ್ರದಾಯಿಕ ತಂಡದ ಆಟಗಳು."),
                "mistake": ("Thinking winning is more important than playing fairly.", "ನ್ಯಾಯಯುತ ಆಟಕ್ಕಿಂತ ಗೆಲುವು ಮಾತ್ರ ಮುಖ್ಯ ಎಂದು ಭಾವಿಸುವುದು."),
                "quiz_seeds": [
                    ("A family with grandparents, parents, and children together is a:", "ಅಜ್ಜ-ಅಜ್ಜಿ, ತಂದೆ-ತಾಯಿ ಮತ್ತು ಮಕ್ಕಳು ಒಟ್ಟಿಗೆ ಇರುವ ಕುಟುಂಬ:", ["Joint family", "Nuclear family", "Single family", "Hostel"], 0, "Extended family living together.", "ಅವಿಭಕ್ತ ಕುಟುಂಬ."),
                    ("Which is a traditional Indian outdoor team game?", "ಭಾರತದ ಸಾಂಪ್ರದಾಯಿಕ ಹೊರಾಂಗಣ ತಂಡದ ಆಟ ಯಾವುದು?", ["Kabaddi", "Video game", "Solitaire", "Chess"], 0, "Requires teamwork and breath control.", "ಕಬಡ್ಡಿ."),
                    ("Who grows food grains for the whole community?", "ಇಡೀ ಸಮುದಾಯಕ್ಕೆ ಆಹಾರ ಧಾನ್ಯ ಬೆಳೆಯುವವರು ಯಾರು?", ["Farmer", "Tailor", "Pilot", "Painter"], 0, "Works on agricultural land.", "ರೈತ."),
                    ("Good sportsmanship means:", "ಉತ್ತಮ ಕ್ರೀಡಾ ಮನೋಭಾವ ಎಂದರೆ:", ["Respecting rules and opponents", "Cheating to win", "Fighting", "Quitting early"], 0, "Play fair and respect all.", "ನಿಯಮ ಮತ್ತು ಎದುರಾಳಿಗಳನ್ನು ಗೌರವಿಸುವುದು."),
                    ("How do neighbours help in a community?", "ಸಮುದಾಯದಲ್ಲಿ ನೆರೆಹೊರೆಯವರು ಹೇಗೆ ನೆರವಾಗುತ್ತಾರೆ?", ["Sharing joy and helping in emergencies", "Creating noise", "Littering", "Ignoring everyone"], 0, "Mutual support.", "ಕಷ್ಟ ಸುಖಗಳಲ್ಲಿ ಸಹಾಯ ಮಾಡುತ್ತಾರೆ."),
                ]
            },
            {
                "id": "c05_evs_ch03",
                "title": "Air, Water & Agriculture",
                "title_kn": "ವಾಯು, ನೀರು ಮತ್ತು ಕೃಷಿ",
                "recap": "Air contains nitrogen (78%), oxygen (21%), and other gases. Agriculture feeds everyone through soil prep, sowing, irrigation, and harvesting.",
                "recap_kn": "ಗಾಳಿಯಲ್ಲಿ ನೈಟ್ರೋಜನ್ (78%), ಆಮ್ಲಜನಕ (21%) ಮತ್ತು ಇತರ ಅನಿಲಗಳಿವೆ. ಕೃಷಿಯು ಮಣ್ಣು ಹದಗೊಳಿಸುವುದರಿಂದ ಕೊಯ್ಲಿನವರೆಗೆ ಆಹಾರ ನೀಡುತ್ತದೆ.",
                "terms": [
                    ("Air Composition", "ಗಾಳಿಯ ಘಟಕಗಳು", "78% Nitrogen, 21% Oxygen, 1% CO2 & other gases.", "78% ನೈಟ್ರೋಜನ್, 21% ಆಮ್ಲಜನಕ, 1% ಇತರ ಅನಿಲ."),
                    ("Irrigation", "ನೀರಾವರಿ", "Supplying water to crops in fields.", "ಬೆಳೆಗಳಿಗೆ ನೀರು ಪೂರೈಸುವುದು.")
                ],
                "formula": "Soil Prep -> Sowing -> Manuring -> Irrigation -> Harvesting",
                "formula_kn": "ಉಳುಮೆ -> ಬಿತ್ತನೆ -> ಗೊಬ್ಬರ -> ನೀರಾವರಿ -> ಕೊಯ್ಲು",
                "widget": "water_cycle",
                "example": ("Drip irrigation delivers water drop by drop to plant roots, saving water.", "ಹನಿ ನೀರಾವರಿ ಸಸ್ಯದ ಬೇರುಗಳಿಗೆ ನೇರವಾಗಿ ನೀರು ನೀಡಿ ನೀರನ್ನು ಉಳಿಸುತ್ತದೆ."),
                "mistake": ("Thinking oxygen is the largest gas in air (Nitrogen is 78%).", "ಗಾಳಿಯಲ್ಲಿ ಆಮ್ಲಜನಕ ಅತಿ ಹೆಚ್ಚು ಇದೆ ಎಂದು ಭಾವಿಸುವುದು (ನೈಟ್ರೋಜನ್ 78%)."),
                "quiz_seeds": [
                    ("Which gas makes up about 78% of Earth's air?", "ಭೂಮಿಯ ಗಾಳಿಯಲ್ಲಿ ಸುಮಾರು 78% ಇರುವ ಅನಿಲ ಯಾವುದು?", ["Nitrogen", "Oxygen", "Carbon dioxide", "Helium"], 0, "Largest component of air.", "ನೈಟ್ರೋಜನ್."),
                    ("Which gas is essential for burning and breathing?", "ಉರಿಯಲು ಮತ್ತು ಉಸಿರಾಟಕ್ಕೆ ಅಗತ್ಯವಾದ ಅನಿಲ ಯಾವುದು?", ["Oxygen", "Nitrogen", "Argon", "Neon"], 0, "Makes up 21% of air.", "ಆಮ್ಲಜನಕ."),
                    ("Which irrigation method saves the most water?", "ಅತಿ ಹೆಚ್ಚು ನೀರನ್ನು ಉಳಿಸುವ ನೀರಾವರಿ ವಿಧಾನ ಯಾವುದು?", ["Drip irrigation", "Flooding fields", "Wasting canal water", "Open hose"], 0, "Water goes drop by drop to roots.", "ಹನಿ ನೀರಾವರಿ."),
                    ("What is the first step of farming before sowing seeds?", "ಬೀಜ ಬಿತ್ತುವ ಮೊದಲು ಕೃಷಿಯ ಮೊದಲ ಹಂತ ಯಾವುದು?", ["Ploughing / preparing soil", "Harvesting", "Selling grain", "Storing"], 0, "Loosening the soil.", "ಭೂಮಿಯನ್ನು ಉಳುವುದು / ಮಣ್ಣು ಹದಗೊಳಿಸುವುದು."),
                    ("What causes air pollution?", "ವಾಯು ಮಾಲಿನ್ಯಕ್ಕೆ ಕಾರಣವೇನು?", ["Smoke from vehicles and factories", "Planting trees", "Windmills", "Rain"], 0, "Harmful smoke and dust.", "ವಾಹನ ಮತ್ತು ಕಾರ್ಖಾನೆಗಳ ಹೊಗೆ."),
                ]
            }
        ]
    },
    {
        "id": "c05_eng",
        "name": "English (SL)",
        "name_kn": "ಇಂಗ್ಲಿಷ್ (English SL)",
        "icon_name": "menu_book",
        "color_hex": "#0EA5E9",
        "order_index": 3,
        "chapters": [
            {
                "id": "c05_eng_ch01",
                "title": "Love for Animals & True Friendship",
                "title_kn": "ಘಟಕ 1 & 2: ಪ್ರಾಣಿ ಪ್ರೇಮ ಮತ್ತು ನಿಜವಾದ ಸ್ನೇಹ",
                "recap": "Practice kindness to animals, naming words (nouns), and simple present tense forms.",
                "recap_kn": "ಪ್ರಾಣಿಗಳ ಮೇಲಿನ ದಯೆ, ನಾಮಪದಗಳು ಮತ್ತು ಸರಳ ವರ್ತಮಾನ ಕಾಲವನ್ನು ಕಲಿಯಿರಿ.",
                "terms": [
                    ("Simple Present", "ಸರಳ ವರ್ತಮಾನ ಕಾಲ", "Habits & facts: 'He reads', 'They play'.", "ನಿತ್ಯದ ಕ್ರಿಯೆಗಳು ಮತ್ತು ಸತ್ಯಗಳು."),
                    ("Friendship", "ಸ್ನೇಹ", "Helping and standing by a friend in need.", "ಕಷ್ಟದಲ್ಲಿ ಸ್ನೇಹಿತರಿಗೆ ನೆರವಾಗುವುದು.")
                ],
                "formula": "He/She/It + verb-s (plays) | I/You/We/They + verb (play)",
                "formula_kn": "He/She/It + verb-s | I/You/We/They + verb",
                "widget": "vocab_match",
                "example": ("'An elephant is a gentle giant.' -> 'elephant' is a noun, 'gentle' is an adjective.", "'ಆನೆ ಒಂದು ಸೌಮ್ಯ ದೈತ್ಯ ಪ್ರಾಣಿ.'"),
                "mistake": ("Forgetting -s on the verb with he/she/it in simple present.", "He/She/It ಜೊತೆ ಕ್ರಿಯಾಪದಕ್ಕೆ -s ಸೇರಿಸಲು ಮರೆಯುವುದು."),
                "quiz_seeds": [
                    ("Choose the correct verb: She ___ to school every day.", "ಸರಿಯಾದ ಕ್ರಿಯಾಪದ ಆರಿಸಿ: She ___ to school every day.", ["walks", "walk", "walking", "walked"], 0, "Singular subject 'She' takes -s.", "ಏಕವಚನ 'She' ಜೊತೆ -s ಬರುತ್ತದೆ."),
                    ("Choose the correct verb: They ___ football.", "ಸರಿಯಾದ ಕ್ರಿಯಾಪದ ಆರಿಸಿ: They ___ football.", ["play", "plays", "playing", "is play"], 0, "Plural 'They' takes base verb.", "ಬಹುವಚನ 'They' ಜೊತೆ ಮೂಲ ಕ್ರಿಯಾಪದ."),
                    ("A true friend always:", "ನಿಜವಾದ ಸ್ನೇಹಿತ ಯಾವಾಗಲೂ:", ["Helps in times of need", "Tells lies", "Cheats", "Runs away"], 0, "A friend in need is a friend indeed.", "ಕಷ್ಟದಲ್ಲಿ ನೆರವಾಗುತ್ತಾನೆ."),
                    ("Opposite of 'cruel' is:", "'cruel' ನ ವಿರುದ್ಧ ಪದ:", ["kind", "angry", "harsh", "bad"], 0, "Showing love and care.", "ದಯಾಳು."),
                    ("Which is a naming word?", "ನಾಮಪದ ಯಾವುದು?", ["Elephant", "Run", "Quickly", "Softly"], 0, "Name of an animal.", "ಪ್ರಾಣಿಯ ಹೆಸರು."),
                ]
            },
            {
                "id": "c05_eng_ch02",
                "title": "The Child Who Saved the Forest & The Boss Who Cares",
                "title_kn": "ಘಟಕ 3 & 4: ಕಾಡನ್ನು ಉಳಿಸಿದ ಬಾಲಕಿ ಮತ್ತು ಕಾಳಜಿಯುಳ್ಳ ನಾಯಕ",
                "recap": "Understand forest conservation, respect for workers, and simple past tense verbs.",
                "recap_kn": "ಅರಣ್ಯ ಸಂರಕ್ಷಣೆ, ಶ್ರಮಿಕರಿಗೆ ಗೌರವ ಮತ್ತು ಸರಳ ಭೂತಕಾಲದ ಕ್ರಿಯಾಪದಗಳನ್ನು ಕಲಿಯಿರಿ.",
                "terms": [
                    ("Conservation", "ಸಂರಕ್ಷಣೆ", "Protecting trees and wildlife from harm.", "ಮರಗಳು ಮತ್ತು ವನ್ಯಜೀವಿಗಳನ್ನು ರಕ್ಷಿಸುವುದು."),
                    ("Past Tense", "ಭೂತಕಾಲ", "saved, cared, planted, wrote.", "ಮುಗಿದ ಕ್ರಿಯೆಗಳು.")
                ],
                "formula": "Present: save -> Past: saved | care -> cared",
                "formula_kn": "ವರ್ತಮಾನ: save -> ಭೂತ: saved",
                "widget": "vocab_match",
                "example": ("'The villagers hugged the trees to save the forest.'", "'ಗ್ರಾಮಸ್ಥರು ಕಾಡನ್ನು ಉಳಿಸಲು ಮರಗಳನ್ನು ಅಪ್ಪಿಕೊಂಡರು.'"),
                "mistake": ("Mixing present and past tense in the same sentence.", "ಒಂದೇ ವಾಕ್ಯದಲ್ಲಿ ವರ್ತಮಾನ ಮತ್ತು ಭೂತಕಾಲವನ್ನು ಬೆರೆಸುವುದು."),
                "quiz_seeds": [
                    ("Past tense of 'save' is:", "'save' ನ ಭೂತಕಾಲ:", ["saved", "saving", "saves", "save"], 0, "Add -d.", "-d ಸೇರಿಸಿ."),
                    ("Why did the child want to save the forest?", "ಬಾಲಕಿ ಕಾಡನ್ನು ಏಕೆ ಉಳಿಸಲು ಬಯಸಿದಳು?", ["Trees give life, air, and shelter to animals", "To build a mall", "To burn wood", "To sell land"], 0, "Forests support all life.", "ಕಾಡುಗಳು ಎಲ್ಲಾ ಜೀವಿಗಳಿಗೆ ಆಧಾರ."),
                    ("Past tense of 'write' is:", "'write' ನ ಭೂತಕಾಲ:", ["wrote", "writed", "writing", "writes"], 0, "Irregular verb.", "ಅನಿಯಮಿತ ಕ್ರಿಯಾಪದ."),
                    ("A good leader or boss always:", "ಉತ್ತಮ ನಾಯಕ ಯಾವಾಗಲೂ:", ["Cares for workers and listens", "Shouts at everyone", "Ignores safety", "Is selfish"], 0, "Shows empathy and fairness.", "ಕೆಲಸಗಾರರ ಬಗ್ಗೆ ಕಾಳಜಿ ವಹಿಸುತ್ತಾರೆ."),
                    ("Opposite of 'brave' is:", "'brave' ನ ವಿರುದ್ಧ ಪದ:", ["cowardly", "bold", "strong", "courageous"], 0, "Not brave.", "ಹೇಡಿ."),
                ]
            }
        ]
    },
    {
        "id": "c05_kan",
        "name": "Kannada (FL)",
        "name_kn": "ಕನ್ನಡ (ಪ್ರಥಮ ಭಾಷೆ)",
        "icon_name": "translate",
        "color_hex": "#D97706",
        "order_index": 4,
        "chapters": [
            {
                "id": "c05_kan_ch01",
                "title": "ಒಟ್ಟಿಗೆ ಬಾಳುವ ಆನಂದ ಮತ್ತು ನದಿಯ ಅಳಲು",
                "title_kn": "ಒಟ್ಟಿಗೆ ಬಾಳುವ ಆನಂದ ಮತ್ತು ನದಿಯ ಅಳಲು",
                "recap": "'ಒಗ್ಗಟ್ಟಿನಲ್ಲಿ ಬಲವಿದೆ' ಎಂಬ ಜನಪದ ಕಥೆಯ ನೀತಿ ಹಾಗೂ ನದಿಗಳನ್ನು ಕಲುಷಿತಗೊಳಿಸಬಾರದು ಎಂಬ ಪರಿಸರ ಜಾಗೃತಿ ('ನದಿಯ ಅಳಲು').",
                "recap_kn": "'ಒಗ್ಗಟ್ಟಿನಲ್ಲಿ ಬಲವಿದೆ' ಎಂಬ ಜನಪದ ಕಥೆಯ ನೀತಿ ಹಾಗೂ ನದಿಗಳನ್ನು ಕಲುಷಿತಗೊಳಿಸಬಾರದು ಎಂಬ ಪರಿಸರ ಜಾಗೃತಿ ('ನದಿಯ ಅಳಲು').",
                "terms": [
                    ("ಒಗ್ಗಟ್ಟು", "Unity", "ಎಲ್ಲರೂ ಒಟ್ಟಾಗಿ ಬಾಳಿದರೆ ಸುಖ ಮತ್ತು ಬಲವಿರುತ್ತದೆ.", "Strength and happiness in living united."),
                    ("ಜಲಮಾಲಿನ್ಯ", "Water Pollution", "ನದಿಗಳಿಗೆ ಕಸ ಮತ್ತು ಕೊಳಚೆ ಬಿಡುವುದರಿಂದ ಆಗುವ ಹಾನಿ.", "Harm caused by dumping waste into rivers.")
                ],
                "formula": "ಒಗ್ಗಟ್ಟಿನಲ್ಲಿ ಬಲವಿದೆ | ನದಿಗಳನ್ನು ಸ್ವಚ್ಛವಾಗಿಡಿ",
                "formula_kn": "ಒಗ್ಗಟ್ಟಿನಲ್ಲಿ ಬಲವಿದೆ | ನದಿಗಳನ್ನು ಸ್ವಚ್ಛವಾಗಿಡಿ",
                "widget": "vocab_match",
                "example": ("ಅಮ್ಮನ ಮರ ಮತ್ತು ಅಮ್ಮನ ಕಲ್ಲು ಒಟ್ಟಿಗೆ ಇದ್ದಾಗ ಸುಖವಾಗಿದ್ದವು.", "The tree and stone lived happily together in unity."),
                "mistake": ("ನದಿಗಳ ಮಾಲಿನ್ಯಕ್ಕೆ ಮನುಷ್ಯರೇ ಕಾರಣ ಎಂಬುದನ್ನು ಮರೆಯುವುದು.", "Forgetting human responsibility in river pollution."),
                "quiz_seeds": [
                    ("'ಒಟ್ಟಿಗೆ ಬಾಳುವ ಆನಂದ' ಪಾಠದ ಮುಖ್ಯ ಸಂದೇಶವೇನು?", "Main message of 'Ottige Baluva Ananda'?", ["ಒಗ್ಗಟ್ಟಿನಲ್ಲಿ ಬಲವಿದೆ", "ದ್ವೇಷಿಸಬೇಕು", "ಜಗಳವಾಡಬೇಕು", "ಒಂಟಿಯಾಗಿರಬೇಕು"], 0, "Unity is strength.", "ಒಗ್ಗಟ್ಟಿನಲ್ಲಿ ಬಲವಿದೆ."),
                    ("ನದಿಯು ಏಕೆ ಅಳುತ್ತಿತ್ತು?", "Why was the river crying?", ["ಜನರು ಕಸ ಹಾಕಿ ಕಲುಷಿತಗೊಳಿಸಿದ್ದಕ್ಕೆ", "ನೀರು ಹೆಚ್ಚಾಗಿದ್ದಕ್ಕೆ", "ಮೀನುಗಳಿದ್ದಕ್ಕೆ", "ಮಳೆ ಬಂದಿದ್ದಕ್ಕೆ"], 0, "Because of pollution.", "ಜನರು ಕಸ ಹಾಕಿ ಕಲುಷಿತಗೊಳಿಸಿದ್ದಕ್ಕೆ."),
                    ("'ಆನಂದ' ಪದದ ವಿರುದ್ಧ ಪದ:", "Opposite of 'Ananda'?", ["ದುಃಖ / ವಿಷಾದ", "ಸಂತೋಷ", "ನಗು", "ಉಲ್ಲಾಸ"], 0, "ಆನಂದ x ದುಃಖ.", "Joy x Sorrow."),
                    ("ನದಿಗಳನ್ನು ರಕ್ಷಿಸಲು ನಾವು ಏನು ಮಾಡಬೇಕು?", "What should we do to protect rivers?", ["ಕಸ ಮತ್ತು ಪ್ಲಾಸ್ಟಿಕ್ ಹಾಕಬಾರದು", "ಕೊಳಚೆ ಬಿಡಬೇಕು", "ಮರ ಕಡಿಯಬೇಕು", "ನೀರು ವ್ಯರ್ಥ ಮಾಡಬೇಕು"], 0, "Keep rivers clean.", "ಕಸ ಹಾಕಬಾರದು."),
                    ("'ಹಳ್ಳಿ' ಪದದ ಬಹುವಚನ:", "Plural of 'Halli'?", ["ಹಳ್ಳಿಗಳು", "ಹಳ್ಳಿಯ", "ಹಳ್ಳಿಕ್ಕೆ", "ಹಳ್ಳಿಯಿಂದ"], 0, "Add -ಗಳು.", "-ಗಳು ಸೇರಿಸಿ."),
                ]
            },
            {
                "id": "c05_kan_ch02",
                "title": "ಸ್ವಾತಂತ್ರ್ಯದ ಹಣತೆ ಮತ್ತು ವಚನಗಳು",
                "title_kn": "ಗಿಡಮರ, ಸ್ವಾತಂತ್ರ್ಯದ ಹಣತೆ ಮತ್ತು ವಚನಗಳು",
                "recap": "ಕೆ.ಎಸ್. ನಿಸಾರ್ ಅಹಮ್ಮದ್ ಅವರ 'ಸ್ವಾತಂತ್ರ್ಯದ ಹಣತೆ' ಪದ್ಯ ಹಾಗೂ ಬಸವಣ್ಣ, ಅಕ್ಕಮಹಾದೇವಿ, ಅಂಬಿಗರ ಚೌಡಯ್ಯ ಅವರ ವಚನಗಳ ನೀತಿ.",
                "recap_kn": "ಕೆ.ಎಸ್. ನಿಸಾರ್ ಅಹಮ್ಮದ್ ಅವರ 'ಸ್ವಾತಂತ್ರ್ಯದ ಹಣತೆ' ಪದ್ಯ ಹಾಗೂ ಬಸವಣ್ಣ, ಅಕ್ಕಮಹಾದೇವಿ, ಅಂಬಿಗರ ಚೌಡಯ್ಯ ಅವರ ವಚನಗಳ ನೀತಿ.",
                "terms": [
                    ("ವಚನಗಳು", "Vachanas", "12ನೇ ಶತಮಾನದ ಶರಣರ ಸರಳ ಕನ್ನಡ ನೀತಿ ವಾಕ್ಯಗಳು.", "12th-century moral verses in simple Kannada."),
                    ("ಕಾಯಕ", "Work/Duty", "ನಿಷ್ಠೆಯಿಂದ ಮಾಡುವ ಪ್ರಾಮಾಣಿಕ ಕೆಲಸವೇ ಕೈಲಾಸ.", "Honest work is worship.")
                ],
                "formula": "ದಯವೇ ಧರ್ಮದ ಮೂಲವಯ್ಯ - ಬಸವಣ್ಣ",
                "formula_kn": "ದಯವೇ ಧರ್ಮದ ಮೂಲವಯ್ಯ - ಬಸವಣ್ಣ",
                "widget": "vocab_match",
                "example": ("ಸಕಲ ಜೀವಾತ್ಮರಿಗೆ ಲೇಸನ್ನೇ ಬಯಸುವುದು ವಚನಗಳ ಸಾರವಾಗಿದೆ.", "Wishing good for all living beings is the essence of Vachanas."),
                "mistake": ("ವಚನಕಾರರ ಅಂಕಿತನಾಮಗಳನ್ನು ಗೊಂದಲ ಮಾಡಿಕೊಳ್ಳುವುದು.", "Mixing up Vachana composers' pen names (ankita)."),
                "quiz_seeds": [
                    ("'ಸ್ವಾತಂತ್ರ್ಯದ ಹಣತೆ' ಪದ್ಯದ ಕವಿ ಯಾರು?", "Poet of 'Swatantryada Hanate'?", ["ಕೆ.ಎಸ್. ನಿಸಾರ್ ಅಹಮ್ಮದ್", "ಕುವೆಂಪು", "ಬೇಂದ್ರೆ", "ಕಾರಂತ"], 0, "K.S. Nissar Ahmed.", "ಕೆ.ಎಸ್. ನಿಸಾರ್ ಅಹಮ್ಮದ್."),
                    ("'ದಯವೇ ಧರ್ಮದ ಮೂಲವಯ್ಯ' ಎಂದವರು ಯಾರು?", "Who said 'Compassion is the root of Dharma'?", ["ಬಸವಣ್ಣ", "ಕುವೆಂಪು", "ಪಂಪ", "ರನ್ನ"], 0, "Basavanna.", "ಬಸವಣ್ಣ."),
                    ("ವಚನಕಾರರು ಯಾವ ಭಾಷೆಯಲ್ಲಿ ವಚನಗಳನ್ನು ರಚಿಸಿದರು?", "In which language were Vachanas composed?", ["ಸರಳ ಕನ್ನಡ", "ಸಂಸ್ಕೃತ", "ಇಂಗ್ಲಿಷ್", "ಹಿಂದಿ"], 0, "Simple Kannada.", "ಸರಳ ಕನ್ನಡ."),
                    ("'ಹಣತೆ' ಎಂದರೆ ಏನು?", "Meaning of 'Hanate'?", ["ಮಣ್ಣಿನ ದೀಪ", "ಹೂವು", "ಮರ", "ಪುಸ್ತಕ"], 0, "Earthen lamp.", "ಮಣ್ಣಿನ ದೀಪ."),
                    ("'ಸ್ವಾತಂತ್ರ್ಯ' ಪದದ ವಿರುದ್ಧ ಪದ:", "Opposite of 'Swatantrya'?", ["ಪಾರತಂತ್ರ್ಯ", "ಬೆಳಕು", "ದೇಶ", "ಶಾಂತಿ"], 0, "Freedom x Slavery.", "ಸ್ವಾತಂತ್ರ್ಯ x ಪಾರತಂತ್ರ್ಯ."),
                ]
            }
        ]
    }
]
