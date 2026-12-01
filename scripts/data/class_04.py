# Verified Karnataka State Board Class 4 Curriculum (2026-27)
# Part 1 Only across all 4 subjects; English & Kannada mediums mapped to common stable concept IDs.

CLASS_META = {
    "class_id": "class_4",
    "grade": 4,
    "bundle_id": "bundle_class_04_v1",
    "version": "1.0.0",
    "schema_version": "2.0",
    "board": "Karnataka State Board (KTBS / DSERT)",
    "academic_year": "2026-27",
    "curriculum_coverage": "Part 1 Only (Partial Annual Syllabus: Mathematics, EVS, English SL, Kannada FL)",
    "minimum_app_version": "2.0.0",
    "sources": [
        {"subject": "Mathematics", "textbook": "4th English Maths Part 1 2026-27.pdf / 4th Kannada Maths Part-1 2026-27.pdf", "part": "Part 1", "chapters": "1-9"},
        {"subject": "Environmental Studies", "textbook": "4th English EVS Part 1 2026-27.pdf / 4th Kannada EVS Part-1 2026-27.pdf", "part": "Part 1", "chapters": "1-12"},
        {"subject": "English", "textbook": "4th English SL Part-1 2026-27.pdf", "part": "Part 1", "chapters": "Units 1-5"},
        {"subject": "Kannada", "textbook": "4th KANNADA FL Part 1 2026-27.pdf", "part": "Part 1", "chapters": "Lessons 1-8"}
    ]
}

SUBJECTS = [
    {
        "id": "c04_math",
        "name": "Mathematics",
        "name_kn": "ಗಣಿತ (Mathematics)",
        "icon_name": "calculate",
        "color_hex": "#4F46E5",
        "order_index": 1,
        "chapters": [
            {
                "id": "c04_math_ch01",
                "title": "Perimeter and Area of Simple Geometrical Figures",
                "title_kn": "ಸರಳ ರೇಖಾಕೃತಿಗಳ ಸುತ್ತಳತೆ ಮತ್ತು ವಿಸ್ತೀರ್ಣ",
                "recap": "Perimeter is the total boundary length around a figure; Area is the space enclosed inside it.",
                "recap_kn": "ಸುತ್ತಳತೆ ಎಂದರೆ ಆಕೃತಿಯ ಸುತ್ತಲಿನ ಒಟ್ಟು ಗಡಿಯ ಉದ್ದ; ವಿಸ್ತೀರ್ಣ ಎಂದರೆ ಆಕೃತಿಯ ಒಳಗಿರುವ ಜಾಗ.",
                "terms": [
                    ("Perimeter", "ಸುತ್ತಳತೆ", "Sum of all outer sides.", "ಎಲ್ಲಾ ಹೊರ ಬದಿಗಳ ಮೊತ್ತ."),
                    ("Area", "ವಿಸ್ತೀರ್ಣ", "Space covered inside a closed figure (sq. units).", "ಆಕೃತಿ ಆವರಿಸುವ ಒಳಗಿನ ಜಾಗ (ಚದರ ಘಟಕ).")
                ],
                "formula": "Perimeter of Rectangle = 2 × (l + b) | Square = 4 × side",
                "formula_kn": "ಆಯತದ ಸುತ್ತಳತೆ = 2 × (ಉದ್ದ + ಅಗಲ) | ಚೌಕದ ಸುತ್ತಳತೆ = 4 × ಬದಿ",
                "widget": "shapes",
                "example": ("A square garden of side 5 m has perimeter 4 × 5 = 20 m and area 5 × 5 = 25 sq. m.", "5 ಮೀ ಬದಿಯ ಚೌಕ ತೋಟದ ಸುತ್ತಳತೆ 4 × 5 = 20 ಮೀ ಮತ್ತು ವಿಸ್ತೀರ್ಣ 25 ಚ.ಮೀ."),
                "mistake": ("Mixing up perimeter (cm/m) and area (sq. cm/sq. m).", "ಸುತ್ತಳತೆ ಮತ್ತು ವಿಸ್ತೀರ್ಣದ ಸೂತ್ರ ಹಾಗೂ ಘಟಕಗಳನ್ನು ಗೊಂದಲ ಮಾಡಿಕೊಳ್ಳುವುದು."),
                "quiz_seeds": [
                    ("Find the perimeter of a square of side 6 cm.", "6 ಸೆಂ.ಮೀ ಬದಿಯ ಚೌಕದ ಸುತ್ತಳತೆ ಕಂಡುಹಿಡಿಯಿರಿ.", ["24 cm", "12 cm", "36 cm", "18 cm"], 0, "4 × 6 = 24 cm.", "4 × 6 = 24 ಸೆಂ.ಮೀ."),
                    ("Find the area of a square of side 4 m.", "4 ಮೀ ಬದಿಯ ಚೌಕದ ವಿಸ್ತೀರ್ಣ ಎಷ್ಟು?", ["16 sq. m", "8 sq. m", "12 sq. m", "20 sq. m"], 0, "4 × 4 = 16 sq. m.", "4 × 4 = 16 ಚ.ಮೀ."),
                    ("Perimeter of a rectangle with length 5 cm and breadth 3 cm:", "ಉದ್ದ 5 ಸೆಂ.ಮೀ ಮತ್ತು ಅಗಲ 3 ಸೆಂ.ಮೀ ಇರುವ ಆಯತದ ಸುತ್ತಳತೆ:", ["16 cm", "15 cm", "8 cm", "10 cm"], 0, "2 × (5 + 3) = 16 cm.", "2 × (5 + 3) = 16 ಸೆಂ.ಮೀ."),
                    ("What is the area of a rectangle 6 m long and 2 m wide?", "6 ಮೀ ಉದ್ದ ಮತ್ತು 2 ಮೀ ಅಗಲವಿರುವ ಆಯತದ ವಿಸ್ತೀರ್ಣ ಎಷ್ಟು?", ["12 sq. m", "16 sq. m", "8 sq. m", "10 sq. m"], 0, "6 × 2 = 12.", "6 × 2 = 12."),
                    ("Boundary length of a triangle with sides 3 cm, 4 cm, 5 cm:", "3, 4, 5 ಸೆಂ.ಮೀ ಬದಿಗಳಿರುವ ತ್ರಿಭುಜದ ಸುತ್ತಳತೆ:", ["12 cm", "15 cm", "60 cm", "9 cm"], 0, "3 + 4 + 5 = 12.", "3 + 4 + 5 = 12."),
                ]
            },
            {
                "id": "c04_math_ch02",
                "title": "4-Digit Numbers",
                "title_kn": "ಸಂಖ್ಯೆಗಳು (4-Digit Numbers)",
                "recap": "4-digit numbers go from 1,000 to 9,999 using Thousands, Hundreds, Tens, and Ones.",
                "recap_kn": "ನಾಲ್ಕಂಕಿ ಸಂಖ್ಯೆಗಳು ಸಾವಿರ, ನೂರು, ಹತ್ತು ಮತ್ತು ಬಿಡಿ ಸ್ಥಾನಗಳನ್ನು ಬಳಸಿ 1,000 ರಿಂದ 9,999 ರವರೆಗೆ ಇರುತ್ತವೆ.",
                "terms": [
                    ("Thousands Place", "ಸಾವಿರ ಸ್ಥಾನ", "Fourth digit from the right (× 1000).", "ಬಲದಿಂದ ನಾಲ್ಕನೇ ಅಂಕಿ (× 1000)."),
                    ("Face Value", "ಮುಖಬೆಲೆ", "The digit itself regardless of position.", "ಅಂಕಿಯ ಸ್ವಂತ ಮೌಲ್ಯ.")
                ],
                "formula": "10 Hundreds = 1 Thousand (1,000)",
                "formula_kn": "10 ನೂರುಗಳು = 1 ಸಾವಿರ (1,000)",
                "widget": "place_value",
                "example": ("4,508 = 4000 + 500 + 0 + 8.", "4,508 = 4000 + 500 + 0 + 8."),
                "mistake": ("Omitting zero when writing numbers like 'three thousand five' (3005, not 305).", "'ಮೂರು ಸಾವಿರದ ಐದು' ಅನ್ನು 305 ಎಂದು ತಪ್ಪಾಗಿ ಬರೆಯುವುದು."),
                "quiz_seeds": [
                    ("What is the place value of 7 in 7,432?", "7,432 ರಲ್ಲಿ 7 ರ ಸ್ಥಾನಬೆಲೆ ಎಷ್ಟು?", ["7000", "700", "70", "7"], 0, "7 is in Thousands place.", "7 ಸಾವಿರದ ಸ್ಥಾನದಲ್ಲಿದೆ."),
                    ("Which is the largest 4-digit number?", "ಅತಿ ದೊಡ್ಡ ನಾಲ್ಕಂಕಿ ಸಂಖ್ಯೆ ಯಾವುದು?", ["9,999", "1,000", "9,000", "9,990"], 0, "Four 9s.", "ನಾಲ್ಕು 9 ಗಳು."),
                    ("Write 'four thousand twenty' in figures:", "'ನಾಲ್ಕು ಸಾವಿರದ ಇಪ್ಪತ್ತು' ಅನ್ನು ಅಂಕಿಗಳಲ್ಲಿ ಬರೆಯಿರಿ:", ["4020", "420", "4002", "4200"], 0, "4 thousands, 0 hundreds, 2 tens, 0 ones.", "4 ಸಾವಿರ, 0 ನೂರು, 2 ಹತ್ತು, 0 ಬಿಡಿ."),
                    ("1000 + 300 + 40 + 5 = ?", "1000 + 300 + 40 + 5 = ?", ["1345", "1340", "10345", "1435"], 0, "Combine place values.", "ಸ್ಥಾನಬೆಲೆಗಳನ್ನು ಸೇರಿಸಿ."),
                    ("Which is smaller: 3,490 or 3,409?", "ಯಾವುದು ಚಿಕ್ಕದು: 3,490 ಅಥವಾ 3,409?", ["3,409", "3,490", "Equal", "None"], 0, "Compare tens digit: 0 < 9.", "ಹತ್ತರ ಅಂಕಿ ಹೋಲಿಸಿ: 0 < 9."),
                ]
            },
            {
                "id": "c04_math_ch03",
                "title": "Addition & Subtraction (4-Digit)",
                "title_kn": "ಸಂಕಲನ ಮತ್ತು ವ್ಯವಕಲನ (Addition & Subtraction)",
                "recap": "Add and subtract 4-digit numbers column by column from Ones to Thousands with carrying and borrowing.",
                "recap_kn": "ಬಿಡಿಯಿಂದ ಸಾವಿರದವರೆಗೆ ದಶಕ ಮತ್ತು ಸಾಲ ಪಡೆಯುವ ಕ್ರಮದಲ್ಲಿ 4-ಅಂಕಿ ಸಂಖ್ಯೆಗಳನ್ನು ಕೂಡಿ ಮತ್ತು ಕಳೆಯಿರಿ.",
                "terms": [
                    ("Regrouping", "ಪುನರ್‌ವಿಂಗಡಣೆ", "Carrying 10 to the next higher place or borrowing 1.", "ಮುಂದಿನ ಸ್ಥಾನಕ್ಕೆ ದಶಕ ನೀಡುವುದು ಅಥವಾ ಸಾಲ ಪಡೆಯುವುದು."),
                    ("Estimation", "ಅಂದಾಜು", "Rounding numbers to check reasonableness.", "ಉತ್ತರವನ್ನು ಅಂದಾಜು ಮಾಡಿ ಪರೀಕ್ಷಿಸುವುದು.")
                ],
                "formula": "1 Thousand = 10 Hundreds | 1 Hundred = 10 Tens",
                "formula_kn": "1 ಸಾವಿರ = 10 ನೂರು | 1 ನೂರು = 10 ಹತ್ತು",
                "widget": "number_line",
                "example": ("2,345 + 1,255 = 3,600.", "2,345 + 1,255 = 3,600."),
                "mistake": ("Forgetting to reduce the borrowed digit in the Thousands column.", "ಸಾವಿರ ಸ್ಥಾನದಿಂದ ಸಾಲ ಪಡೆದಾಗ ಆ ಅಂಕಿಯನ್ನು 1 ಕಡಿಮೆ ಮಾಡಲು ಮರೆಯುವುದು."),
                "quiz_seeds": [
                    ("What is 2,400 + 1,300?", "2,400 + 1,300 ಎಷ್ಟು?", ["3,700", "3,600", "3,500", "4,700"], 0, "24 + 13 = 37 hundreds.", "24 + 13 = 37 ನೂರು."),
                    ("What is 5,000 - 1,000?", "5,000 - 1,000 ಎಷ್ಟು?", ["4,000", "6,000", "3,000", "4,999"], 0, "5 thousands - 1 thousand.", "5 ಸಾವಿರ - 1 ಸಾವಿರ."),
                    ("What is 1,999 + 1?", "1,999 + 1 ಎಷ್ಟು?", ["2,000", "1,998", "2,001", "1,900"], 0, "Next number after 1,999.", "1,999 ರ ನಂತರದ ಸಂಖ್ಯೆ."),
                    ("A school has 1,250 boys and 1,150 girls. Total students?", "ಶಾಲೆಯಲ್ಲಿ 1,250 ಹುಡುಗರು ಮತ್ತು 1,150 ಹುಡುಗಿಯರಿದ್ದಾರೆ. ಒಟ್ಟು ವಿದ್ಯಾರ್ಥಿಗಳು?", ["2,400", "2,300", "2,500", "2,200"], 0, "1250 + 1150 = 2400.", "1250 + 1150 = 2400."),
                    ("What is 4,560 - 560?", "4,560 - 560 ಎಷ್ಟು?", ["4,000", "4,500", "3,000", "560"], 0, "Subtracting 560 leaves 4,000.", "560 ಕಳೆದರೆ 4,000 ಉಳಿಯುತ್ತದೆ."),
                ]
            },
            {
                "id": "c04_math_ch04",
                "title": "Multiplication & Division",
                "title_kn": "ಗುಣಾಕಾರ ಮತ್ತು ಭಾಗಾಕಾರ (Multiplication & Division)",
                "recap": "Multiply 2-digit/3-digit numbers and divide with quotient and remainder.",
                "recap_kn": "2 ಮತ್ತು 3 ಅಂಕಿ ಸಂಖ್ಯೆಗಳ ಗುಣಾಕಾರ ಹಾಗೂ ಭಾಗಲಬ್ಧ ಮತ್ತು ಶೇಷ ಸಹಿತ ಭಾಗಾಕಾರ ಕಲಿಯಿರಿ.",
                "terms": [
                    ("Remainder", "ಶೇಷ", "Leftover number after equal division (always < divisor).", "ಭಾಗಿಸಿದ ನಂತರ ಉಳಿಯುವ ಸಂಖ್ಯೆ."),
                    ("Multiplicand", "ಗುಣ್ಯ", "Number being multiplied.", "ಗುಣಿಸಲ್ಪಡುವ ಸಂಖ್ಯೆ.")
                ],
                "formula": "Dividend = (Divisor × Quotient) + Remainder",
                "formula_kn": "ಭಾಜ್ಯ = (ಭಾಜಕ × ಭಾಗಲಬ್ಧ) + ಶೇಷ",
                "widget": "mult_grid",
                "example": ("23 ÷ 4 = 5 with remainder 3 because (4 × 5) + 3 = 23.", "23 ÷ 4 = ಭಾಗಲಬ್ಧ 5, ಶೇಷ 3 ಏಕೆಂದರೆ (4 × 5) + 3 = 23."),
                "mistake": ("Leaving a remainder larger than the divisor.", "ಭಾಜಕಕ್ಕಿಂತ ದೊಡ್ಡ ಶೇಷವನ್ನು ಉಳಿಸುವುದು."),
                "quiz_seeds": [
                    ("What is 25 × 4?", "25 × 4 ಎಷ್ಟು?", ["100", "80", "125", "75"], 0, "Four 25s make 100.", "ನಾಲ್ಕು 25 ಗಳು 100."),
                    ("What is 48 ÷ 6?", "48 ÷ 6 ಎಷ್ಟು?", ["8", "6", "7", "9"], 0, "6 × 8 = 48.", "6 × 8 = 48."),
                    ("When 17 is divided by 5, what is the remainder?", "17 ನ್ನು 5 ರಿಂದ ಭಾಗಿಸಿದಾಗ ಬರುವ ಶೇಷ ಎಷ್ಟು?", ["2", "3", "1", "0"], 0, "5 × 3 = 15, leftover is 17 - 15 = 2.", "5 × 3 = 15, ಉಳಿದದ್ದು 2."),
                    ("What is 14 × 10?", "14 × 10 ಎಷ್ಟು?", ["140", "14", "104", "1400"], 0, "Append one zero when multiplying by 10.", "10 ರಿಂದ ಗುಣಿಸಿದಾಗ ಒಂದು ಸೊನ್ನೆ ಸೇರಿಸಿ."),
                    ("A box holds 12 pens. How many pens in 5 boxes?", "ಒಂದು ಪೆಟ್ಟಿಗೆಯಲ್ಲಿ 12 ಪೆನ್ನುಗಳಿವೆ. 5 ಪೆಟ್ಟಿಗೆಗಳಲ್ಲಿ ಎಷ್ಟು?", ["60", "50", "17", "72"], 0, "12 × 5 = 60.", "12 × 5 = 60."),
                ]
            },
            {
                "id": "c04_math_ch05",
                "title": "Circles, Mental Arithmetic & Fractions",
                "title_kn": "ವೃತ್ತಗಳು, ಮಾನಸಿಕ ಲೆಕ್ಕಾಚಾರ ಮತ್ತು ಭಿನ್ನರಾಶಿ",
                "recap": "A circle has a centre, radius, and diameter (Diameter = 2 × Radius). Fractions represent equal parts like 1/3, 2/5, 3/4.",
                "recap_kn": "ವೃತ್ತಕ್ಕೆ ಕೇಂದ್ರ, ತ್ರಿಜ್ಯ ಮತ್ತು ವ್ಯಾಸ ಇರುತ್ತವೆ (ವ್ಯಾಸ = 2 × ತ್ರಿಜ್ಯ). ಭಿನ್ನರಾಶಿಗಳು ಸಮಾನ ಭಾಗಗಳನ್ನು ತೋರಿಸುತ್ತವೆ.",
                "terms": [
                    ("Radius", "ತ್ರಿಜ್ಯ", "Distance from centre to any point on the circle.", "ವೃತ್ತ ಕೇಂದ್ರದಿಂದ ಪರಿಧಿಗೆ ಇರುವ ದೂರ."),
                    ("Diameter", "ವ್ಯಾಸ", "Line through centre connecting two points (2 × Radius).", "ಕೇಂದ್ರದ ಮೂಲಕ ಹಾದುಹೋಗುವ ಅತಿ ದೊಡ್ಡ ಜ್ಯಾ (2 × ತ್ರಿಜ್ಯ).")
                ],
                "formula": "Diameter = 2 × Radius",
                "formula_kn": "ವ್ಯಾಸ = 2 × ತ್ರಿಜ್ಯ",
                "widget": "fraction",
                "example": ("If radius is 5 cm, diameter is 2 × 5 = 10 cm.", "ತ್ರಿಜ್ಯ 5 ಸೆಂ.ಮೀ ಆದರೆ ವ್ಯಾಸ 2 × 5 = 10 ಸೆಂ.ಮೀ."),
                "mistake": ("Confusing radius and diameter.", "ತ್ರಿಜ್ಯ ಮತ್ತು ವ್ಯಾಸವನ್ನು ಗೊಂದಲ ಮಾಡಿಕೊಳ್ಳುವುದು."),
                "quiz_seeds": [
                    ("If the radius of a circle is 4 cm, what is its diameter?", "ವೃತ್ತದ ತ್ರಿಜ್ಯ 4 ಸೆಂ.ಮೀ ಆದರೆ ಅದರ ವ್ಯಾಸ ಎಷ್ಟು?", ["8 cm", "2 cm", "4 cm", "16 cm"], 0, "Diameter = 2 × radius.", "ವ್ಯಾಸ = 2 × ತ್ರಿಜ್ಯ."),
                    ("Which instrument is used to draw a neat circle?", "ವೃತ್ತವನ್ನು ಎಳೆಯಲು ಬಳಸುವ ಸಾಧನ ಯಾವುದು?", ["Compass", "Scale", "Protractor", "Divider"], 0, "Has a sharp point and pencil holder.", "ಕೈವಾರ (Compass)."),
                    ("In fraction 2/5, what is the numerator?", "2/5 ಭಿನ್ನರಾಶಿಯಲ್ಲಿ ಅಂಶ (Numerator) ಯಾವುದು?", ["2", "5", "7", "3"], 0, "Top number is numerator.", "ಮೇಲಿನ ಸಂಖ್ಯೆ ಅಂಶ."),
                    ("Which fraction is equivalent to 1/2?", "1/2 ಕ್ಕೆ ಸಮನಾದ ಭಿನ್ನರಾಶಿ ಯಾವುದು?", ["2/4", "1/4", "3/4", "2/3"], 0, "Multiply top and bottom by 2.", "ಅಂಶ ಮತ್ತು ಛೇದವನ್ನು 2 ರಿಂದ ಗುಣಿಸಿ."),
                    ("All radii of the same circle are:", "ಒಂದೇ ವೃತ್ತದ ಎಲ್ಲಾ ತ್ರಿಜ್ಯಗಳು:", ["Equal in length", "Different", "Zero", "Triangles"], 0, "Centre to edge is always equal.", "ಕೇಂದ್ರದಿಂದ ಅಂಚಿಗೆ ದೂರ ಸಮಾನ."),
                ]
            }
        ]
    },
    {
        "id": "c04_evs",
        "name": "Environmental Studies",
        "name_kn": "ಪರಿಸರ ಅಧ್ಯಯನ (EVS)",
        "icon_name": "eco",
        "color_hex": "#16A34A",
        "order_index": 2,
        "chapters": [
            {
                "id": "c04_evs_ch01",
                "title": "Animal Kingdom & Honey Bees",
                "title_kn": "ಪ್ರಾಣಿ ಪ್ರಪಂಚ ಮತ್ತು ಸವಿಜೇನು",
                "recap": "Humans and animals depend on each other. Honey bees live in colonies (queen, workers, drones) and collect nectar from flowers.",
                "recap_kn": "ಮನುಷ್ಯರು ಮತ್ತು ಪ್ರಾಣಿಗಳು ಪರಸ್ಪರ ಅವಲಂಬಿಸಿವೆ. ಜೇನುನೊಣಗಳು ಗೂಡಿನಲ್ಲಿ ಒಟ್ಟಾಗಿ ವಾಸಿಸಿ ಹೂವುಗಳಿಂದ ಮಕರಂದ ಸಂಗ್ರಹಿಸುತ್ತವೆ.",
                "terms": [
                    ("Nectar", "ಮಕರಂದ", "Sweet juice in flowers collected by bees.", "ಹೂವುಗಳಲ್ಲಿರುವ ಸಿಹಿ ರಸ."),
                    ("Pollination", "ಪರಾಗಸ್ಪರ್ಶ", "Bees helping plants produce seeds and fruits.", "ಜೇನುನೊಣಗಳು ಸಸ್ಯಗಳ ಫಲವತ್ತತೆಗೆ ಸಹಾಯ ಮಾಡುವುದು.")
                ],
                "formula": "Worker Bees collect Nectar -> Make Honey in Honeycomb",
                "formula_kn": "ಕೆಲಸಗಾರ ನೊಣಗಳು ಮಕರಂದ ತಂದು ಜೇನುಗೂಡಿನಲ್ಲಿ ಜೇನು ತುಪ್ಪ ತಯಾರಿಸುತ್ತವೆ",
                "widget": "classify",
                "example": ("Without bees visiting flowers, many fruits and crops would not grow.", "ಜೇನುನೊಣಗಳು ಹೂವುಗಳಿಗೆ ಭೇಟಿ ನೀಡದಿದ್ದರೆ ಅನೇಕ ಹಣ್ಣು ಮತ್ತು ಬೆಳೆಗಳು ಬೆಳೆಯುವುದಿಲ್ಲ."),
                "mistake": ("Thinking all bees in a hive are queens.", "ಗೂಡಿನಲ್ಲಿರುವ ಎಲ್ಲಾ ನೊಣಗಳು ರಾಣಿ ನೊಣಗಳೆಂದು ಭಾವಿಸುವುದು."),
                "quiz_seeds": [
                    ("Which insect makes honey from flower nectar?", "ಹೂವಿನ ಮಕರಂದದಿಂದ ಜೇನುತುಪ್ಪ ತಯಾರಿಸುವ ಕೀಟ ಯಾವುದು?", ["Honey bee", "Ant", "Butterfly", "Mosquito"], 0, "Lives in a hive.", "ಜೇನುಗೂಡಿನಲ್ಲಿ ವಾಸಿಸುತ್ತದೆ."),
                    ("What shape are the cells in a honeycomb?", "ಜೇನುಗೂಡಿನ ಕೋಣೆಗಳು ಯಾವ ಆಕಾರದಲ್ಲಿರುತ್ತವೆ?", ["Hexagon (6-sided)", "Circle", "Triangle", "Square"], 0, "Six-sided shapes fit with zero gaps.", "ಷಡ್ಭುಜಾಕೃತಿ."),
                    ("How are dogs useful to farmers and homes?", "ನಾಯಿಗಳು ರೈತರಿಗೆ ಮತ್ತು ಮನೆಗಳಿಗೆ ಹೇಗೆ ಉಪಯುಕ್ತ?", ["Guarding homes and farms", "Giving milk", "Laying eggs", "Making honey"], 0, "Faithful guard animals.", "ಮನೆ ಮತ್ತು ತೋಟ ಕಾಯುತ್ತವೆ."),
                    ("Which animal gives us wool for warm clothes?", "ನಮಗೆ ಉಣ್ಣೆ ನೀಡುವ ಪ್ರಾಣಿ ಯಾವುದು?", ["Sheep", "Cow", "Horse", "Cat"], 0, "Fluffy coat used for sweaters.", "ಕುರಿಯಿಂದ ಉಣ್ಣೆ ಸಿಗುತ್ತದೆ."),
                    ("Animals that give birth to babies and feed milk are:", "ಮರಿಗಳಿಗೆ ಜನ್ಮ ನೀಡಿ ಹಾಲುಣಿಸುವ ಪ್ರಾಣಿಗಳು:", ["Mammals", "Reptiles", "Insects", "Fishes"], 0, "Cows, dogs, and humans are mammals.", "ಸಸ್ತನಿಗಳು."),
                ]
            },
            {
                "id": "c04_evs_ch02",
                "title": "Forests, Roots & Flowers",
                "title_kn": "ವನಸಂಚಾರ, ಸಸ್ಯಾಧಾರ ಬೇರು ಮತ್ತು ಪುಷ್ಪರಾಗ",
                "recap": "Forests protect wildlife and rain. Tap roots and fibrous roots hold soil; flowers have petals, sepals, and sweet fragrance.",
                "recap_kn": "ಕಾಡುಗಳು ವನ್ಯಜೀವಿ ಮತ್ತು ಮಳೆಯನ್ನು ರಕ್ಷಿಸುತ್ತವೆ. ತಾಯಿಬೇರು ಮತ್ತು ತಂತುಬೇರುಗಳು ಮಣ್ಣನ್ನು ಹಿಡಿದಿಡುತ್ತವೆ; ಹೂವುಗಳಲ್ಲಿ ದಳಗಳು ಮತ್ತು ಪರಾಗಗಳಿವೆ.",
                "terms": [
                    ("Tap Root", "ತಾಯಿಬೇರು", "One main thick root with side branches (Mango, Carrot).", "ಒಂದು ಮುಖ್ಯ ಬೇರು ಮತ್ತು ಕವಲುಗಳು (ಮಾವು, ಕ್ಯಾರೆಟ್)."),
                    ("Fibrous Root", "ತಂತುಬೇರು", "Cluster of thin roots from stem base (Grass, Paddy).", "ಕಾಂಡದ ಬುಡದಿಂದ ಹೊರಡುವ ತೆಳುವಾದ ಬೇರುಗಳ ಗುಂಪು (ಹುಲ್ಲು, ಭತ್ತ).")
                ],
                "formula": "Roots anchor plant + absorb water + prevent soil erosion",
                "formula_kn": "ಬೇರುಗಳು = ಸಸ್ಯಕ್ಕೆ ಆಧಾರ + ನೀರು ಹೀರುವಿಕೆ + ಮಣ್ಣಿನ ಸವಕಳಿ ತಡೆ",
                "widget": "plant_parts",
                "example": ("Grass has fibrous roots that hold topsoil firmly against rain.", "ಹುಲ್ಲಿನ ತಂತುಬೇರುಗಳು ಮೇಲ್ಮಣ್ಣು ಮಳೆಯಲ್ಲಿ ಕೊಚ್ಚಿಹೋಗದಂತೆ ತಡೆಯುತ್ತವೆ."),
                "mistake": ("Thinking carrots and radishes are fruits instead of edible roots.", "ಕ್ಯಾರೆಟ್ ಮತ್ತು ಮೂಲಂಗಿಯನ್ನು ಬೇರುಗಳ ಬದಲು ಹಣ್ಣು ಎಂದು ಭಾವಿಸುವುದು."),
                "quiz_seeds": [
                    ("Which root type has one thick main root?", "ಒಂದು ದಪ್ಪ ಮುಖ್ಯ ಬೇರನ್ನು ಹೊಂದಿರುವ ಬೇರಿನ ವಿಧ:", ["Tap root", "Fibrous root", "Aerial root", "Leaf root"], 0, "Mango and neem have tap roots.", "ಮಾವು ಮತ್ತು ಬೇವಿಗೆ ತಾಯಿಬೇರು ಇದೆ."),
                    ("Which vegetable is actually a root we eat?", "ನಾವು ತಿನ್ನುವ ಬೇರು ತರಕಾರಿ ಯಾವುದು?", ["Carrot", "Tomato", "Cabbage", "Peas"], 0, "Grows underground.", "ಮಣ್ಣಿನ ಒಳಗೆ ಬೆಳೆಯುತ್ತದೆ."),
                    ("Which part of a flower is usually colourful to attract insects?", "ಕೀಟಗಳನ್ನು ಆಕರ್ಷಿಸಲು ಹೂವಿನ ಯಾವ ಭಾಗ ಬಣ್ಣದಿಂದ ಕೂಡಿರುತ್ತದೆ?", ["Petals", "Roots", "Stem", "Bark"], 0, "Brightly coloured petals.", "ಹೂವಿನ ದಳಗಳು."),
                    ("How do forests help the climate?", "ಕಾಡುಗಳು ಪರಿಸರಕ್ಕೆ ಹೇಗೆ ಸಹಾಯ ಮಾಡುತ್ತವೆ?", ["Bring rain and clean air", "Increase pollution", "Dry up rivers", "Destroy soil"], 0, "Trees release oxygen and moisture.", "ಮರಗಳು ಆಮ್ಲಜನಕ ಮತ್ತು ತೇವಾಂಶ ನೀಡುತ್ತವೆ."),
                    ("Paddy and grass have which kind of root?", "ಭತ್ತ ಮತ್ತು ಹುಲ್ಲು ಯಾವ ಬಗೆಯ ಬೇರನ್ನು ಹೊಂದಿವೆ?", ["Fibrous roots", "Tap roots", "No roots", "Woody trunks"], 0, "Bunch of thin roots.", "ತೆಳುವಾದ ಬೇರುಗಳ ಗುಂಪು."),
                ]
            },
            {
                "id": "c04_evs_ch03",
                "title": "Water Conservation, Food, Shelter & Waste",
                "title_kn": "ಜಲಸಂರಕ್ಷಣೆ, ಆಹಾರ-ಆರೋಗ್ಯ, ವಸತಿ ಮತ್ತು ಕಸ-ರಸ",
                "recap": "Save every drop of water, reduce water pollution, eat balanced food, and separate wet waste (compost) from dry waste (recycling).",
                "recap_kn": "ನೀರಿನ ಪ್ರತಿ ಹನಿಯನ್ನು ಉಳಿಸಿ, ಜಲಮಾಲಿನ್ಯ ತಡೆಯಿರಿ, ಸಮತೋಲಿತ ಆಹಾರ ಸೇವಿಸಿ, ಹಸಿ ಕಸವನ್ನು ಗೊಬ್ಬರ ಮಾಡಿ ಮತ್ತು ಒಣ ಕಸವನ್ನು ಮರುಬಳಕೆ ಮಾಡಿ.",
                "terms": [
                    ("Rainwater Harvesting", "ಮಳೆನೀರು ಕೊಯ್ಲು", "Collecting and storing rainwater for use.", "ಮಳೆನೀರನ್ನು ಸಂಗ್ರಹಿಸಿ ಬಳಸುವುದು."),
                    ("Compost", "ಸಾವಯವ ಗೊಬ್ಬರ", "Wet kitchen/garden waste turned into plant manure.", "ಹಸಿ ಕಸದಿಂದ ತಯಾರಿಸಿದ ಗೊಬ್ಬರ.")
                ],
                "formula": "Wet Waste -> Compost | Dry Waste -> Recycle | Water -> Save",
                "formula_kn": "ಹಸಿ ಕಸ -> ಗೊಬ್ಬರ | ಒಣ ಕಸ -> ಮರುಬಳಕೆ | ನೀರು -> ಉಳಿತಾಯ",
                "widget": "water_cycle",
                "example": ("Vegetable peels go into the green bin (wet waste) to make compost.", "ತರಕಾರಿ ಸಿಪ್ಪೆಗಳನ್ನು ಹಸಿ ಕಸದ ಬುಟ್ಟಿಗೆ ಹಾಕಿ ಗೊಬ್ಬರ ತಯಾರಿಸಬಹುದು."),
                "mistake": ("Throwing plastic bags into wet kitchen waste.", "ಪ್ಲಾಸ್ಟಿಕ್ ಚೀಲಗಳನ್ನು ಹಸಿ ಕಸದೊಂದಿಗೆ ಬೆರೆಸುವುದು."),
                "quiz_seeds": [
                    ("Which bin is used for wet waste like vegetable peels?", "ತರಕಾರಿ ಸಿಪ್ಪೆಯಂತಹ ಹಸಿ ಕಸವನ್ನು ಯಾವ ಬುಟ್ಟಿಗೆ ಹಾಕಬೇಕು?", ["Green bin", "Blue bin", "Red bin", "Roadside"], 0, "Green = organic/wet waste.", "ಹಸಿರು ಬುಟ್ಟಿ = ಹಸಿ ಕಸ."),
                    ("What is 'Waste is Wealth' (ಕಸ-ರಸ) about?", "'ಕಸ-ರಸ' ಪಾಠದ ಮುಖ್ಯ ಉದ್ದೇಶವೇನು?", ["Turning waste into compost or useful items", "Throwing garbage in rivers", "Burning plastic", "Wasting food"], 0, "Recycling and composting.", "ಮರುಬಳಕೆ ಮತ್ತು ಗೊಬ್ಬರ ತಯಾರಿಕೆ."),
                    ("Which practice prevents water pollution?", "ಜಲಮಾಲಿನ್ಯವನ್ನು ತಡೆಯುವ ಕ್ರಮ ಯಾವುದು?", ["Not dumping factory/home waste in lakes", "Washing vehicles in rivers", "Throwing plastic in ponds", "Wasting tap water"], 0, "Keep water bodies clean.", "ಕೆರೆ ನದಿಗಳನ್ನು ಸ್ವಚ್ಛವಾಗಿಡುವುದು."),
                    ("Why do houses in heavy-rainfall regions have sloping roofs?", "ಹೆಚ್ಚು ಮಳೆ ಬೀಳುವ ಪ್ರದೇಶಗಳಲ್ಲಿ ಮನೆಗಳಿಗೆ ಇಳಿಜಾರು ಛಾವಣಿ ಏಕೆ ಇರುತ್ತದೆ?", ["So rainwater drains off easily", "To store snow only", "For decoration only", "To block sunlight"], 0, "Slopes prevent water pooling.", "ಮಳೆನೀರು ಸುಲಭವಾಗಿ ಹರಿದುಹೋಗಲು."),
                    ("On a map, what is the opposite of North?", "ನಕ್ಷೆಯಲ್ಲಿ ಉತ್ತರ ದಿಕ್ಕಿಗೆ ವಿರುದ್ಧ ದಿಕ್ಕು ಯಾವುದು?", ["South", "East", "West", "Top"], 0, "North <-> South.", "ಉತ್ತರ <-> ದಕ್ಷಿಣ."),
                ]
            }
        ]
    },
    {
        "id": "c04_eng",
        "name": "English (SL)",
        "name_kn": "ಇಂಗ್ಲಿಷ್ (English SL)",
        "icon_name": "menu_book",
        "color_hex": "#0EA5E9",
        "order_index": 3,
        "chapters": [
            {
                "id": "c04_eng_ch01",
                "title": "Household Articles & Buildings",
                "title_kn": "ಘಟಕ 1 & 2: ಗೃಹೋಪಯೋಗಿ ವಸ್ತುಗಳು ಮತ್ತು ಕಟ್ಟಡಗಳು",
                "recap": "Identify household tools, building names (hospital, library, market), and singular/plural nouns.",
                "recap_kn": "ಮನೆಯ ವಸ್ತುಗಳು, ಕಟ್ಟಡಗಳ ಹೆಸರುಗಳು ಮತ್ತು ಏಕವಚನ/ಬಹುವಚನ ಪದಗಳನ್ನು ಕಲಿಯಿರಿ.",
                "terms": [
                    ("Singular / Plural", "ಏಕವಚನ / ಬಹುವಚನ", "One (chair) vs Many (chairs).", "ಒಂದು vs ಹಲವು."),
                    ("Prepositions", "ವಿಭಕ್ತಿ ಪ್ರತ್ಯಯಗಳು", "in, on, under, near.", "ಒಳಗೆ, ಮೇಲೆ, ಕೆಳಗೆ, ಹತ್ತಿರ.")
                ],
                "formula": "The clock is ON the wall. | The shoes are UNDER the bed.",
                "formula_kn": "ಗಡಿಯಾರ ಗೋಡೆಯ ಮೇಲಿದೆ (ON). | ಶೂಗಳು ಹಾಸಿಗೆಯ ಕೆಳಗಿವೆ (UNDER).",
                "widget": "vocab_match",
                "example": ("A hospital is a place where doctors treat sick people.", "ಆಸ್ಪತ್ರೆಯಲ್ಲಿ ವೈದ್ಯರು ರೋಗಿಗಳಿಗೆ ಚಿಕಿತ್ಸೆ ನೀಡುತ್ತಾರೆ."),
                "mistake": ("Using 'in' instead of 'on' for wall/table surfaces.", "ಮೇಲ್ಮೈಗೆ 'on' ಬದಲು 'in' ಬಳಸುವುದು."),
                "quiz_seeds": [
                    ("Where do we buy vegetables and fruits?", "ನಾವು ತರಕಾರಿ ಮತ್ತು ಹಣ್ಣುಗಳನ್ನು ಎಲ್ಲಿ ಖರೀದಿಸುತ್ತೇವೆ?", ["Market", "Library", "Post office", "Garage"], 0, "Place for buying goods.", "ಮಾರುಕಟ್ಟೆ."),
                    ("Fill in: The book is ___ the table.", "ಖಾಲಿ ಜಾಗ ತುಂಬಿ: The book is ___ the table.", ["on", "between", "into", "of"], 0, "Touching the top surface.", "ಮೇಲ್ಭಾಗದಲ್ಲಿದೆ."),
                    ("Which is a household article used for sweeping?", "ಮನೆ ಗುಡಿಸಲು ಬಳಸುವ ವಸ್ತು ಯಾವುದು?", ["Broom", "Spoon", "Pillow", "Mirror"], 0, "Used to clean floors.", "ಪೊರಕೆ."),
                    ("Opposite of 'clean' is:", "'clean' ನ ವಿರುದ್ಧ ಪದ:", ["dirty", "neat", "bright", "pure"], 0, "Not clean = dirty.", "ಸ್ವಚ್ಛ x ಕೊಳಕು."),
                    ("Plural of 'child' is:", "'child' ನ ಬಹುವಚನ:", ["children", "childs", "childes", "childrens"], 0, "Irregular plural.", "ಅನಿಯಮಿತ ಬಹುವಚನ."),
                ]
            },
            {
                "id": "c04_eng_ch02",
                "title": "Environment, Travel & Hobbies",
                "title_kn": "ಘಟಕ 3, 4 & 5: ಪರಿಸರ, ಪ್ರಯಾಣ ಮತ್ತು ಹವ್ಯಾಸಗಳು",
                "recap": "Read about nature care, modes of travel, hobbies, and simple past/present tense verbs.",
                "recap_kn": "ಪರಿಸರ ರಕ್ಷಣೆ, ಪ್ರಯಾಣದ ಸಾಧನಗಳು, ಹವ್ಯಾಸಗಳು ಮತ್ತು ಭೂತ/ವರ್ತಮಾನ ಕಾಲದ ಕ್ರಿಯಾಪದಗಳನ್ನು ಕಲಿಯಿರಿ.",
                "terms": [
                    ("Hobby", "ಹವ್ಯಾಸ", "Activity done for joy in free time (reading, gardening).", "ಬಿಡುವಿನ ವೇಳೆಯಲ್ಲಿ ಮಾಡುವ ಇಷ್ಟದ ಕೆಲಸ."),
                    ("Past Tense (-ed)", "ಭೂತಕಾಲ", "Action already finished (walk -> walked).", "ಈಗಾಗಲೇ ಮುಗಿದ ಕ್ರಿಯೆ.")
                ],
                "formula": "Today I walk. -> Yesterday I walked.",
                "formula_kn": "ಇಂದು I walk -> ನಿನ್ನೆ I walked",
                "widget": "vocab_match",
                "example": ("'Meera likes painting and reading.' -> Her hobbies are painting and reading.", "'ಮೀರಾ ಚಿತ್ರಕಲೆ ಮತ್ತು ಓದುವುದನ್ನು ಇಷ್ಟಪಡುತ್ತಾಳೆ.'"),
                "mistake": ("Using 'goed' instead of 'went' as past tense of 'go'.", "'go' ನ ಭೂತಕಾಲಕ್ಕೆ 'went' ಬದಲು 'goed' ಬಳಸುವುದು."),
                "quiz_seeds": [
                    ("What is the past tense of 'go'?", "'go' ನ ಭೂತಕಾಲದ ರೂಪ ಯಾವುದು?", ["went", "goed", "going", "goes"], 0, "Irregular past tense.", "ಅನಿಯಮಿತ ಭೂತಕಾಲ."),
                    ("Which is a healthy hobby?", "ಆರೋಗ್ಯಕರ ಹವ್ಯಾಸ ಯಾವುದು?", ["Gardening", "Wasting water", "Littering", "Fighting"], 0, "Growing plants.", "ತೋಟಗಾರಿಕೆ."),
                    ("A train runs on:", "ರೈಲು ಯಾವುದರ ಮೇಲೆ ಚಲಿಸುತ್ತದೆ?", ["Railway tracks", "Water", "Air", "Sand"], 0, "Iron rails.", "ರೈಲು ಹಳಿಗಳು."),
                    ("We should keep our environment:", "ನಮ್ಮ ಪರಿಸರವನ್ನು ಹೇಗೆ ಇಡಬೇಕು?", ["Clean and green", "Polluted", "Noisy", "Full of plastic"], 0, "Plant trees and avoid litter.", "ಸ್ವಚ್ಛ ಮತ್ತು ಹಸಿರು."),
                    ("Choose the past tense of 'play':", "'play' ನ ಭೂತಕಾಲ ಆರಿಸಿ:", ["played", "playing", "plays", "player"], 0, "Add -ed.", "-ed ಸೇರಿಸಿ."),
                ]
            }
        ]
    },
    {
        "id": "c04_kan",
        "name": "Kannada (FL)",
        "name_kn": "ಕನ್ನಡ (ಪ್ರಥಮ ಭಾಷೆ)",
        "icon_name": "translate",
        "color_hex": "#D97706",
        "order_index": 4,
        "chapters": [
            {
                "id": "c04_kan_ch01",
                "title": "ಕನ್ನಡಮ್ಮನ ಹರಕೆ ಮತ್ತು ಬುದ್ಧಿವಂತ ರಾಮಕೃಷ್ಣ",
                "title_kn": "ಕನ್ನಡಮ್ಮನ ಹರಕೆ ಮತ್ತು ಬುದ್ಧಿವಂತ ರಾಮಕೃಷ್ಣ",
                "recap": "ರಾಷ್ಟ್ರಕವಿ ಕುವೆಂಪು ಅವರ 'ಕನ್ನಡಮ್ಮನ ಹರಕೆ' ಪದ್ಯದ ಭಾವಾರ್ಥ ಹಾಗೂ ತೆನಾಲಿ ರಾಮಕೃಷ್ಣನ ಸಮಯಸ್ಫೂರ್ತಿ.",
                "recap_kn": "ರಾಷ್ಟ್ರಕವಿ ಕುವೆಂಪು ಅವರ 'ಕನ್ನಡಮ್ಮನ ಹರಕೆ' ಪದ್ಯದ ಭಾವಾರ್ಥ ಹಾಗೂ ತೆನಾಲಿ ರಾಮಕೃಷ್ಣನ ಸಮಯಸ್ಫೂರ್ತಿ.",
                "terms": [
                    ("ಕುವೆಂಪು", "Kuvempu", "ಕನ್ನಡದ ಮೊದಲ ಜ್ಞಾನಪೀಠ ಪ್ರಶಸ್ತಿ ವಿಜೇತ ಕವಿ.", "First Jnanpith awardee poet in Kannada."),
                    ("ಸಮಯಸ್ಫೂರ್ತಿ", "Presence of mind", "ಸಂದರ್ಭಕ್ಕೆ ತಕ್ಕಂತೆ ಬುದ್ಧಿವಂತಿಕೆಯಿಂದ ಯೋಚಿಸುವುದು.", "Quick, wise thinking in a situation.")
                ],
                "formula": "ಕವಿ: ಕುವೆಂಪು | ಪದ್ಯ: ಕನ್ನಡಮ್ಮನ ಹರಕೆ",
                "formula_kn": "ಕವಿ: ಕುವೆಂಪು | ಪದ್ಯ: ಕನ್ನಡಮ್ಮನ ಹರಕೆ",
                "widget": "vocab_match",
                "example": ("ಬುದ್ಧಿವಂತ ರಾಮಕೃಷ್ಣನು ತನ್ನ ಚತುರತೆಯಿಂದ ಸಮಸ್ಯೆಯನ್ನು ಬಗೆಹರಿಸಿದನು.", "Wise Ramakrishna solved the problem using wit."),
                "mistake": ("ಕುವೆಂಪು ಅವರ ಪೂರ್ಣ ಹೆಸರನ್ನು (ಕುಪ್ಪಳ್ಳಿ ವೆಂಕಟಪ್ಪ ಪುಟ್ಟಪ್ಪ) ಮರೆಯುವುದು.", "Forgetting Kuvempu's full name."),
                "quiz_seeds": [
                    ("'ಕನ್ನಡಮ್ಮನ ಹರಕೆ' ಪದ್ಯದ ಕವಿ ಯಾರು?", "Poet of 'Kannadammana Harake'?", ["ಕುವೆಂಪು", "ದ.ರಾ. ಬೇಂದ್ರೆ", "ಜಿ.ಪಿ. ರಾಜರತ್ನಂ", "ಪಂಜೆ ಮಂಗೇಶರಾವ್"], 0, "Rashtrakavi Kuvempu.", "ರಾಷ್ಟ್ರಕವಿ ಕುವೆಂಪು."),
                    ("ರಾಮಕೃಷ್ಣನು ತನ್ನ ಸಮಸ್ಯೆಯನ್ನು ಹೇಗೆ ಬಗೆಹರಿಸಿದನು?", "How did Ramakrishna solve his problem?", ["ಬುದ್ಧಿವಂತಿಕೆಯಿಂದ", "ಕೋಪದಿಂದ", "ಅಳುವುದರಿಂದ", "ಓಡಿಹೋಗಿ"], 0, "With wisdom and wit.", "ಬುದ್ಧಿವಂತಿಕೆಯಿಂದ."),
                    ("'ಹರಕೆ' ಪದದ ಅರ್ಥವೇನು?", "Meaning of 'Harake'?", ["ಆಶೀರ್ವಾದ / ಬೇಡಿಕೆ", "ಶಾಪ", "ಕೋಪ", "ಭಯ"], 0, "Blessing / vow.", "ಆಶೀರ್ವಾದ / ಬೇಡಿಕೆ."),
                    ("'ಬುದ್ಧಿವಂತ' ಪದದ ವಿರುದ್ಧ ಪದ:", "Opposite of 'Buddhivanta'?", ["ಮೂರ್ಖ", "ಜಾಣ", "ಚತುರ", "ವಿದ್ವಾಂಸ"], 0, "Wise x Foolish.", "ಬುದ್ಧಿವಂತ x ಮೂರ್ಖ."),
                    ("ಕನ್ನಡ ನಾಡಿನ ಪ್ರಮುಖ ಭಾಷೆ ಯಾವುದು?", "Main language of Karnataka?", ["ಕನ್ನಡ", "ತಮಿಳು", "ತೆಲುಗು", "ಮರಾಠಿ"], 0, "Kannada.", "ಕನ್ನಡ."),
                ]
            },
            {
                "id": "c04_kan_ch02",
                "title": "ವೀರಮಾತೆ ಜೀಜಾಬಾಯಿ, ಮಳೆ ಮತ್ತು ತಾಯಿಗೊಂದು ಪತ್ರ",
                "title_kn": "ವೀರಮಾತೆ ಜೀಜಾಬಾಯಿ, ಮಳೆ, ಅಜ್ಜಿಯ ತೋಟ ಮತ್ತು ತಾಯಿಗೊಂದು ಪತ್ರ",
                "recap": "ಜೀಜಾಬಾಯಿ ಅವರ ಧೈರ್ಯ ಮತ್ತು ಮಾರ್ಗದರ್ಶನ, ಮಳೆಯ ಮಹತ್ವ ('ಮಳೆ' ಪದ್ಯ), ಹಾಗೂ ಪತ್ರ ಬರೆಯುವ ಕ್ರಮ.",
                "recap_kn": "ಜೀಜಾಬಾಯಿ ಅವರ ಧೈರ್ಯ ಮತ್ತು ಮಾರ್ಗದರ್ಶನ, ಮಳೆಯ ಮಹತ್ವ ('ಮಳೆ' ಪದ್ಯ), ಹಾಗೂ ಪತ್ರ ಬರೆಯುವ ಕ್ರಮ.",
                "terms": [
                    ("ಜೀಜಾಬಾಯಿ", "Jijabai", "ಛತ್ರಪತಿ ಶಿವಾಜಿ ಮಹಾರಾಜರ ತಾಯಿ ಮತ್ತು ಪ್ರಥಮ ಗುರು.", "Mother and first teacher of Chhatrapati Shivaji."),
                    ("ಪತ್ರ ಲೇಖನ", "Letter Writing", "ದಿನಾಂಕ, ಸಂಬೋಧನೆ, ವಿಷಯ ಮತ್ತು ವಂದನೆಗಳನ್ನು ಒಳಗೊಂಡಿರುತ್ತದೆ.", "Includes date, salutation, body, and closing.")
                ],
                "formula": "ಪತ್ರದ ಭಾಗಗಳು: ಸ್ಥಳ, ದಿನಾಂಕ -> ಸಂಬೋಧನೆ -> ವಿಷಯ -> ಇಂತಿ ನಮಸ್ಕಾರ",
                "formula_kn": "ಪತ್ರದ ಭಾಗಗಳು: ಸ್ಥಳ, ದಿನಾಂಕ -> ಸಂಬೋಧನೆ -> ವಿಷಯ -> ಇಂತಿ ನಮಸ್ಕಾರ",
                "widget": "vocab_match",
                "example": ("ಮಳೆ ಬಂದಾಗ ಭೂಮಿ ಹಸಿರಾಗುತ್ತದೆ ಮತ್ತು ರೈತರಿಗೆ ಸಂತೋಷವಾಗುತ್ತದೆ.", "Rain makes the earth green and helps farmers grow crops."),
                "mistake": ("ಪತ್ರದಲ್ಲಿ ದಿನಾಂಕ ಮತ್ತು ಸಂಬೋಧನೆಯನ್ನು ಬರೆಯಲು ಮರೆಯುವುದು.", "Forgetting date and salutation in a letter."),
                "quiz_seeds": [
                    ("ವೀರಮಾತೆ ಜೀಜಾಬಾಯಿ ಯಾರ ತಾಯಿ?", "Veeramate Jijabai was the mother of:", ["ಶಿವಾಜಿ", "ಅಶೋಕ", "ಅಕ್ಬರ್", "ಕೃಷ್ಣದೇವರಾಯ"], 0, "Chhatrapati Shivaji.", "ಛತ್ರಪತಿ ಶಿವಾಜಿ."),
                    ("ಮಳೆ ಬಂದಾಗ ರೈತರು ಏನು ಮಾಡುತ್ತಾರೆ?", "What do farmers do when rain arrives?", ["ಬೆಳೆ ಬಿತ್ತುತ್ತಾರೆ", "ಮನೆ ಕೆಡವುತ್ತಾರೆ", "ಮರ ಕಡಿಯುತ್ತಾರೆ", "ನೀರು ಚೆಲ್ಲುತ್ತಾರೆ"], 0, "Sowing crops.", "ಬೆಳೆ ಬಿತ್ತುತ್ತಾರೆ."),
                    ("'ತಾಯಿ' ಪದಕ್ಕೆ ಸಮಾನಾರ್ಥಕ ಪದ:", "Synonym for 'Taayi' (mother)?", ["ಅಮ್ಮ / ಮಾತೆ", "ತಂದೆ", "ಅಣ್ಣ", "ತಂಗಿ"], 0, "Amma or Maate.", "ಅಮ್ಮ / ಮಾತೆ."),
                    ("ತಾಯಿಗೆ ಪತ್ರ ಬರೆಯುವಾಗ ಹೇಗೆ ಸಂಬೋಧಿಸಬೇಕು?", "How to address mother in a letter?", ["ಪೂಜ್ಯ / ಪ್ರೀತಿಯ ಅಮ್ಮನವರಿಗೆ", "ಗೆಳೆಯನಿಗೆ", "ವ್ಯಾಪಾರಿಗೆ", "ಅಪರಿಚಿತರಿಗೆ"], 0, "Respectful greeting.", "ಪೂಜ್ಯ ಅಮ್ಮನವರಿಗೆ."),
                    ("'ಸಂತೋಷ' ಪದದ ವಿರುದ್ಧ ಪದ:", "Opposite of 'Santosha'?", ["ದುಃಖ", "ಆನಂದ", "ನಗು", "ಹರ್ಷ"], 0, "ಸಂತೋಷ x ದುಃಖ.", "Happiness x Sadness."),
                ]
            }
        ]
    }
]
