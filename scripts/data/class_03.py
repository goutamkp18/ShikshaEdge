# Verified Karnataka State Board Class 3 Curriculum (2026-27)
# Sources:
# - 3rd Kannada Maths Part-1 & Part-2 (Complete, 12 chapters)
# - 3rd Kannada EVS Part-1 & Part-2 (Complete, 25 lessons grouped into core revision units)
# - 3rd English SL Part-1 (5 units)
# - 3rd KANNADA FL Part-1 (8 lessons)

CLASS_META = {
    "class_id": "class_3",
    "grade": 3,
    "bundle_id": "bundle_class_03_v1",
    "version": "1.0.0",
    "schema_version": "2.0",
    "board": "Karnataka State Board (KTBS / DSERT)",
    "academic_year": "2026-27",
    "curriculum_coverage": "Complete: Mathematics (Parts 1 & 2), EVS (Parts 1 & 2); Part 1 Only: English (SL), Kannada (FL)",
    "minimum_app_version": "2.0.0",
    "sources": [
        {"subject": "Mathematics", "textbook": "3rd Kannada Maths Part-1 2026-27.pdf", "part": "Part 1", "chapters": "1-5"},
        {"subject": "Mathematics", "textbook": "3rd Kannada Maths Part-2 2026-27.pdf", "part": "Part 2", "chapters": "6-12"},
        {"subject": "Environmental Studies", "textbook": "3rd Kannada EVS Part-1 2026-27.pdf", "part": "Part 1", "chapters": "1-12"},
        {"subject": "Environmental Studies", "textbook": "3rd Kannada EVS Part-2 2026-27.pdf", "part": "Part 2", "chapters": "13-25"},
        {"subject": "English", "textbook": "3rd English SL Part - 1 2026-27.pdf", "part": "Part 1", "chapters": "Units 1-5"},
        {"subject": "Kannada", "textbook": "3rd  KANNADA FL  Part 1 2026-27.pdf", "part": "Part 1", "chapters": "Lessons 1-8"}
    ]
}

SUBJECTS = [
    {
        "id": "c03_math",
        "name": "Mathematics",
        "name_kn": "ಗಣಿತ (Mathematics)",
        "icon_name": "calculate",
        "color_hex": "#4F46E5",
        "order_index": 1,
        "chapters": [
            {
                "id": "c03_math_ch01",
                "title": "Shapes and Spatial Understanding",
                "title_kn": "ಆಕೃತಿಗಳು (Shapes)",
                "recap": "Plane shapes (circle, square, triangle, rectangle) and solid shapes (cube, cuboid, sphere, cone, cylinder) have distinct corners, edges, and faces.",
                "recap_kn": "ಸಮತಲ ಆಕೃತಿಗಳು (ವೃತ್ತ, ಚೌಕ, ತ್ರಿಭುಜ, ಆಯತ) ಮತ್ತು ಘನಾಕೃತಿಗಳು (ಘನ, ಆಯತಘನ, ಗೋಳ, ಶಂಕು, ಸಿಲಿಂಡರ್) ತಮ್ಮದೇ ಆದ ಮೂಲೆಗಳು, ಅಂಚುಗಳು ಮತ್ತು ಮುಖಗಳನ್ನು ಹೊಂದಿರುತ್ತವೆ.",
                "terms": [
                    ("Corner (Vertex)", "ಮೂಲೆ (ಶೃಂಗ)", "Point where two sides or edges meet.", "ಎರಡು ಬದಿಗಳು ಅಥವಾ ಅಂಚುಗಳು ಸೇರುವ ಬಿಂದು."),
                    ("Edge", "ಅಂಚು", "Straight or curved line segment forming a shape boundary.", "ಆಕೃತಿಯ ಗಡಿಯನ್ನು ರೂಪಿಸುವ ರೇಖೆ."),
                    ("Face", "ಮುಖ", "Flat or curved surface of a solid object.", "ಘನ ವಸ್ತುವಿನ ಸಮತಟ್ಟಾದ ಅಥವಾ ವಕ್ರ ಮೇಲ್ಮೈ.")
                ],
                "formula": "Square: 4 equal sides, 4 corners | Triangle: 3 sides, 3 corners | Circle: 0 corners",
                "formula_kn": "ಚೌಕ: 4 ಸಮನಾದ ಬದಿಗಳು, 4 ಮೂಲೆಗಳು | ತ್ರಿಭುಜ: 3 ಬದಿಗಳು, 3 ಮೂಲೆಗಳು | ವೃತ್ತ: 0 ಮೂಲೆಗಳು",
                "widget": "shapes",
                "example": ("A dice is shaped like a cube with 6 flat square faces, 12 edges, and 8 corners.", "ಒಂದು ದಾಳವು ಘನದ ಆಕಾರದಲ್ಲಿದ್ದು 6 ಚೌಕಾಕಾರದ ಮುಖಗಳು, 12 ಅಂಚುಗಳು ಮತ್ತು 8 ಮೂಲೆಗಳನ್ನು ಹೊಂದಿದೆ."),
                "mistake": ("Confusing a square (2D flat) with a cube (3D solid), or thinking a circle has 1 corner.", "ಚೌಕ (2D ಸಮತಲ) ಮತ್ತು ಘನ (3D) ನಡುವೆ ಗೊಂದಲ ಮಾಡಿಕೊಳ್ಳುವುದು ಅಥವಾ ವೃತ್ತಕ್ಕೆ 1 ಮೂಲೆ ಇದೆ ಎಂದು ಭಾವಿಸುವುದು."),
                "quiz_seeds": [
                    ("How many sides does a triangle have?", "ತ್ರಿಭುಜಕ್ಕೆ ಎಷ್ಟು ಬದಿಗಳಿವೆ?", ["3", "4", "2", "5"], 0, "Count the straight lines in a triangle.", "ತ್ರಿಭುಜದಲ್ಲಿರುವ ನೇರ ರೇಖೆಗಳನ್ನು ಎಣಿಸಿ."),
                    ("Which shape has 0 corners?", "ಯಾವ ಆಕೃತಿಗೆ 0 ಮೂಲೆಗಳಿವೆ?", ["Circle", "Square", "Triangle", "Rectangle"], 0, "It is completely round.", "ಇದು ಸಂಪೂರ್ಣವಾಗಿ ದುಂಡಾಗಿದೆ."),
                    ("How many corners does a square have?", "ಚೌಕಕ್ಕೆ ಎಷ್ಟು ಮೂಲೆಗಳಿವೆ?", ["4", "3", "5", "6"], 0, "A square has 4 sides meeting at 4 corners.", "ಚೌಕದಲ್ಲಿ 4 ಬದಿಗಳು 4 ಮೂಲೆಗಳಲ್ಲಿ ಸೇರುತ್ತವೆ."),
                    ("Which object is shaped like a sphere?", "ಗೋಳದ ಆಕಾರದಲ್ಲಿರುವ ವಸ್ತು ಯಾವುದು?", ["Football", "Book", "Matchbox", "Ice-cream cone"], 0, "Think of a round ball.", "ದುಂಡಾದ ಚೆಂಡನ್ನು ನೆನಪಿಸಿಕೊಳ್ಳಿ."),
                    ("A rectangle has how many sides?", "ಆಯತಕ್ಕೆ ಎಷ್ಟು ಬದಿಗಳಿವೆ?", ["4", "3", "6", "2"], 0, "Opposite sides of a rectangle are equal.", "ಆಯತದ ಎದುರು ಬದಿಗಳು ಸಮನಾಗಿರುತ್ತವೆ."),
                ]
            },
            {
                "id": "c03_math_ch02",
                "title": "3-Digit Numbers & Place Value",
                "title_kn": "ಸಂಖ್ಯೆಗಳು (Numbers)",
                "recap": "3-digit numbers range from 100 to 999 using Hundreds, Tens, and Ones places.",
                "recap_kn": "ಮೂರಂಕಿ ಸಂಖ್ಯೆಗಳು ನೂರು, ಹತ್ತು ಮತ್ತು ಬಿಡಿ ಸ್ಥಾನಗಳನ್ನು ಬಳಸಿ 100 ರಿಂದ 999 ರವರೆಗೆ ಇರುತ್ತವೆ.",
                "terms": [
                    ("Place Value", "ಸ್ಥಾನಬೆಲೆ", "Value of a digit based on its position (Hundreds, Tens, Ones).", "ಅಂಕಿಯ ಸ್ಥಾನದ ಆಧಾರದ ಮೇಲೆ ಅದರ ಮೌಲ್ಯ (ನೂರು, ಹತ್ತು, ಬಿಡಿ)."),
                    ("Expanded Form", "ವಿಸ್ತೃತ ರೂಪ", "Writing a number as sum of place values, e.g., 345 = 300 + 40 + 5.", "ಸಂಖ್ಯೆಯನ್ನು ಸ್ಥಾನಬೆಲೆಗಳ ಮೊತ್ತವಾಗಿ ಬರೆಯುವುದು, ಉದಾ: 345 = 300 + 40 + 5."),
                    ("Successor", "ಉತ್ತರ ಸಂಖ್ಯೆ", "The number that comes immediately after (+1).", "ತಕ್ಷಣ ನಂತರ ಬರುವ ಸಂಖ್ಯೆ (+1).")
                ],
                "formula": "Value = (Hundreds × 100) + (Tens × 10) + (Ones × 1)",
                "formula_kn": "ಮೌಲ್ಯ = (ನೂರು × 100) + (ಹತ್ತು × 10) + (ಬಿಡಿ × 1)",
                "widget": "place_value",
                "example": ("In 472: 4 is in Hundreds (400), 7 is in Tens (70), and 2 is in Ones (2).", "472 ರಲ್ಲಿ: 4 ನೂರರ ಸ್ಥಾನ (400), 7 ಹತ್ತರ ಸ್ಥಾನ (70), ಮತ್ತು 2 ಬಿಡಿ ಸ್ಥಾನದಲ್ಲಿದೆ (2)."),
                "mistake": ("Writing 300 + 40 + 5 as 300405 instead of 345.", "300 + 40 + 5 ಅನ್ನು 345 ಬದಲಿಗೆ 300405 ಎಂದು ಬರೆಯುವುದು."),
                "quiz_seeds": [
                    ("What is the place value of 5 in 528?", "528 ರಲ್ಲಿ 5 ರ ಸ್ಥಾನಬೆಲೆ ಎಷ್ಟು?", ["500", "50", "5", "52"], 0, "5 is in the Hundreds place.", "5 ನೂರರ ಸ್ಥಾನದಲ್ಲಿದೆ."),
                    ("Which is the smallest 3-digit number?", "ಅತ್ಯಂತ ಚಿಕ್ಕ ಮೂರಂಕಿ ಸಂಖ್ಯೆ ಯಾವುದು?", ["100", "101", "99", "999"], 0, "It comes right after 99.", "ಇದು 99 ರ ನಂತರ ಬರುತ್ತದೆ."),
                    ("What is the expanded form of 604?", "604 ರ ವಿಸ್ತೃತ ರೂಪ ಯಾವುದು?", ["600 + 0 + 4", "60 + 4", "600 + 40", "6 + 0 + 4"], 0, "There are 0 tens in 604.", "604 ರಲ್ಲಿ ಹತ್ತರ ಸ್ಥಾನದಲ್ಲಿ 0 ಇದೆ."),
                    ("Which number is greater: 489 or 498?", "ಯಾವ ಸಂಖ್ಯೆ ದೊಡ್ಡದು: 489 ಅಥವಾ 498?", ["498", "489", "Both are equal", "Cannot say"], 0, "Compare the Tens digit: 9 > 8.", "ಹತ್ತರ ಸ್ಥಾನದ ಅಂಕಿಯನ್ನು ಹೋಲಿಸಿ: 9 > 8."),
                    ("What comes just before 300?", "300 ಕ್ಕಿಂತ ತಕ್ಷಣ ಹಿಂದೆ ಬರುವ ಸಂಖ್ಯೆ ಯಾವುದು?", ["299", "301", "290", "200"], 0, "Subtract 1 from 300.", "300 ರಿಂದ 1 ಕಳೆಯಿರಿ."),
                ]
            },
            {
                "id": "c03_math_ch03",
                "title": "Addition of 3-Digit Numbers",
                "title_kn": "ಸಂಕಲನ (Addition)",
                "recap": "Add Ones first, then Tens, then Hundreds. Carry over when a column sum is 10 or more.",
                "recap_kn": "ಮೊದಲು ಬಿಡಿ, ನಂತರ ಹತ್ತು, ಆಮೇಲೆ ನೂರರ ಸ್ಥಾನಗಳನ್ನು ಕೂಡಿರಿ. ಮೊತ್ತ 10 ಅಥವಾ ಹೆಚ್ಚಾದರೆ ದಶಕ (carry) ತೆಗೆದುಕೊಳ್ಳಿ.",
                "terms": [
                    ("Addends", "ಸಂಕಲ್ಯಗಳು", "Numbers being added together.", "ಕೂಡಲಾಗುತ್ತಿರುವ ಸಂಖ್ಯೆಗಳು."),
                    ("Sum", "ಮೊತ್ತ", "The final result of addition.", "ಸಂಕಲನದ ಅಂತಿಮ ಉತ್ತರ."),
                    ("Carry Over", "ದಶಕ ತೆಗೆದುಕೊಳ್ಳುವುದು", "Regrouping 10 ones into 1 ten.", "10 ಬಿಡಿಗಳನ್ನು 1 ಹತ್ತಾಗಿ ಪರಿವರ್ತಿಸುವುದು.")
                ],
                "formula": "Ones -> Tens -> Hundreds (Right to Left)",
                "formula_kn": "ಬಿಡಿ -> ಹತ್ತು -> ನೂರು (ಬಲದಿಂದ ಎಡಕ್ಕೆ)",
                "widget": "number_line",
                "example": ("245 + 138: 5+8=13 (write 3, carry 1); 4+3+1=8; 2+1=3 -> 383.", "245 + 138: 5+8=13 (3 ಬರೆಯಿರಿ, 1 ದಶಕ); 4+3+1=8; 2+1=3 -> 383."),
                "mistake": ("Forgetting to add the carried-over 1 to the next column.", "ಮುಂದಿನ ಸ್ಥಾನಕ್ಕೆ ತಂದ ದಶಕ 1 ಅನ್ನು ಕೂಡಲು ಮರೆಯುವುದು."),
                "quiz_seeds": [
                    ("What is 125 + 234?", "125 + 234 ಎಷ್ಟು?", ["359", "349", "369", "358"], 0, "Add each column without carrying.", "ದಶಕವಿಲ್ಲದೆ ಪ್ರತಿ ಸ್ಥಾನವನ್ನು ಕೂಡಿರಿ."),
                    ("What is 248 + 135?", "248 + 135 ಎಷ್ಟು?", ["383", "373", "382", "393"], 0, "8 + 5 = 13, carry 1 to tens.", "8 + 5 = 13, ಹತ್ತರ ಸ್ಥಾನಕ್ಕೆ 1 ದಶಕ."),
                    ("Adding 0 to 456 gives:", "456 ಕ್ಕೆ 0 ಕೂಡಿದರೆ ಸಿಗುವ ಉತ್ತರ:", ["456", "0", "457", "460"], 0, "Zero added to any number keeps it unchanged.", "ಯಾವುದೇ ಸಂಖ್ಯೆಗೆ 0 ಕೂಡಿದರೆ ಅದೇ ಸಂಖ್ಯೆ ಬರುತ್ತದೆ."),
                    ("Raju has 140 marbles and gets 60 more. Total?", "ರಾಜು ಬಳಿ 140 ಗೋಲಿಗಳಿವೆ, ಇನ್ನೂ 60 ಸಿಕ್ಕವು. ಒಟ್ಟು ಎಷ್ಟು?", ["200", "180", "210", "190"], 0, "140 + 60 = 200.", "140 + 60 = 200."),
                    ("What is 399 + 1?", "399 + 1 ಎಷ್ಟು?", ["400", "398", "401", "310"], 0, "1 more than 399 is 400.", "399 ಕ್ಕಿಂತ 1 ಹೆಚ್ಚು 400."),
                ]
            },
            {
                "id": "c03_math_ch04",
                "title": "Subtraction of 3-Digit Numbers",
                "title_kn": "ವ್ಯವಕಲನ (Subtraction)",
                "recap": "Subtract from Ones to Hundreds. Borrow 1 ten (= 10 ones) when the top digit is smaller.",
                "recap_kn": "ಬಿಡಿಯಿಂದ ನೂರರವರೆಗೆ ಕಳೆಯಿರಿ. ಮೇಲಿನ ಅಂಕಿ ಚಿಕ್ಕದಾಗಿದ್ದರೆ ಪಕ್ಕದ ಸ್ಥಾನದಿಂದ 1 ದಶಕ ಸಾಲ ಪಡೆಯಿರಿ.",
                "terms": [
                    ("Difference", "ವ್ಯತ್ಯಾಸ", "The result after subtracting one number from another.", "ಒಂದು ಸಂಖ್ಯೆಯಿಂದ ಇನ್ನೊಂದನ್ನು ಕಳೆದಾಗ ಬರುವ ಉತ್ತರ."),
                    ("Borrowing", "ಸಾಲ ಪಡೆಯುವುದು", "Regrouping 1 ten into 10 ones to subtract.", "ಕಳೆಯಲು 1 ಹತ್ತನ್ನು 10 ಬಿಡಿಗಳಾಗಿ ಬಿಡಿಸುವುದು.")
                ],
                "formula": "Check answer: Difference + Subtrahend = Minuend",
                "formula_kn": "ಉತ್ತರ ಪರೀಕ್ಷೆ: ವ್ಯತ್ಯಾಸ + ಕಳೆದ ಸಂಖ್ಯೆ = ಮೂಲ ಸಂಖ್ಯೆ",
                "widget": "number_line",
                "example": ("352 - 127: Borrow 1 ten -> 12-7=5; 4-2=2; 3-1=2 -> 225.", "352 - 127: 1 ಹತ್ತು ಸಾಲ -> 12-7=5; 4-2=2; 3-1=2 -> 225."),
                "mistake": ("Subtracting the smaller top digit from the bigger bottom digit instead of borrowing.", "ಸಾಲ ಪಡೆಯದೆ ಕೆಳಗಿನ ದೊಡ್ಡ ಅಂಕಿಯಿಂದ ಮೇಲಿನ ಚಿಕ್ಕ ಅಂಕಿಯನ್ನು ಕಳೆಯುವುದು."),
                "quiz_seeds": [
                    ("What is 450 - 120?", "450 - 120 ಎಷ್ಟು?", ["330", "320", "340", "230"], 0, "Subtract ones, tens, and hundreds.", "ಬಿಡಿ, ಹತ್ತು ಮತ್ತು ನೂರನ್ನು ಕಳೆಯಿರಿ."),
                    ("What is 300 - 1?", "300 - 1 ಎಷ್ಟು?", ["299", "301", "290", "199"], 0, "One less than 300.", "300 ಕ್ಕಿಂತ 1 ಕಡಿಮೆ."),
                    ("A shop had 245 apples and sold 128. How many left?", "ಅಂಗಡಿಯಲ್ಲಿ 245 ಸೇಬುಗಳಿದ್ದವು, 128 ಮಾರಾಟವಾದವು. ಉಳಿದವು ಎಷ್ಟು?", ["117", "127", "123", "115"], 0, "Borrow 1 ten: 15 - 8 = 7.", "1 ಹತ್ತು ಸಾಲ ಪಡೆಯಿರಿ: 15 - 8 = 7."),
                    ("What is 567 - 567?", "567 - 567 ಎಷ್ಟು?", ["0", "1", "567", "10"], 0, "Subtracting a number from itself gives 0.", "ಒಂದು ಸಂಖ್ಯೆಯಿಂದ ಅದೇ ಸಂಖ್ಯೆಯನ್ನು ಕಳೆದರೆ 0."),
                    ("If 420 - 115 = 305, then 305 + 115 = ?", "420 - 115 = 305 ಆದರೆ, 305 + 115 = ?", ["420", "305", "115", "535"], 0, "Addition is the reverse of subtraction.", "ಸಂಕಲನವು ವ್ಯವಕಲನದ ವಿರುದ್ಧ ಕ್ರಿಯೆಯಾಗಿದೆ."),
                ]
            },
            {
                "id": "c03_math_ch05",
                "title": "Multiplication Basics",
                "title_kn": "ಗುಣಾಕಾರ (Multiplication)",
                "recap": "Multiplication is quick repeated addition of equal groups. Any number × 0 = 0, and × 1 = same number.",
                "recap_kn": "ಗುಣಾಕಾರ ಎಂದರೆ ಸಮಾನ ಗುಂಪುಗಳ ಪುನರಾವರ್ತಿತ ಸಂಕಲನ. ಯಾವುದೇ ಸಂಖ್ಯೆ × 0 = 0, ಮತ್ತು × 1 = ಅದೇ ಸಂಖ್ಯೆ.",
                "terms": [
                    ("Product", "ಗುಣಲಬ್ಧ", "The result of multiplying two numbers.", "ಎರಡು ಸಂಖ್ಯೆಗಳನ್ನು ಗುಣಿಸಿದಾಗ ಬರುವ ಉತ್ತರ."),
                    ("Equal Groups", "ಸಮಾನ ಗುಂಪುಗಳು", "Groups having the exact same count of items.", "ಒಂದೇ ಸಂಖ್ಯೆಯ ವಸ್ತುಗಳನ್ನು ಹೊಂದಿರುವ ಗುಂಪುಗಳು.")
                ],
                "formula": "4 × 3 = 3 + 3 + 3 + 3 = 12",
                "formula_kn": "4 × 3 = 3 + 3 + 3 + 3 = 12",
                "widget": "mult_grid",
                "example": ("5 plates with 6 laddoos each = 5 × 6 = 30 laddoos.", "5 ತಟ್ಟೆಗಳಲ್ಲಿ ತಲಾ 6 ಲಡ್ಡುಗಳಿದ್ದರೆ = 5 × 6 = 30 ಲಡ್ಡುಗಳು."),
                "mistake": ("Thinking 7 × 0 = 7 instead of 0.", "7 × 0 = 7 ಎಂದು ತಪ್ಪಾಗಿ ಭಾವಿಸುವುದು."),
                "quiz_seeds": [
                    ("What is 6 × 4?", "6 × 4 ಎಷ್ಟು?", ["24", "20", "28", "10"], 0, "Add 6 four times.", "6 ಅನ್ನು 4 ಬಾರಿ ಕೂಡಿರಿ."),
                    ("What is 9 × 0?", "9 × 0 ಎಷ್ಟು?", ["0", "9", "1", "90"], 0, "Multiplying any number by 0 gives 0.", "ಯಾವುದೇ ಸಂಖ್ಯೆಯನ್ನು 0 ದಿಂದ ಗುಣಿಸಿದರೆ 0 ಬರುತ್ತದೆ."),
                    ("4 + 4 + 4 + 4 + 4 is equal to:", "4 + 4 + 4 + 4 + 4 ಇದಕ್ಕೆ ಸಮನಾಗಿದೆ:", ["5 × 4", "4 × 4", "6 × 4", "5 + 4"], 0, "Count how many 4s are added.", "ಎಷ್ಟು 4 ಗಳನ್ನು ಕೂಡಲಾಗಿದೆ ಎಂದು ಎಣಿಸಿ."),
                    ("A bicycle has 2 wheels. How many wheels do 8 bicycles have?", "ಒಂದು ಸೈಕಲ್‌ಗೆ 2 ಚಕ್ರಗಳಿವೆ. 8 ಸೈಕಲ್‌ಗಳಿಗೆ ಎಷ್ಟು ಚಕ್ರಗಳು?", ["16", "10", "14", "18"], 0, "8 × 2 = 16.", "8 × 2 = 16."),
                    ("What is 12 × 1?", "12 × 1 ಎಷ್ಟು?", ["12", "1", "13", "0"], 0, "Any number multiplied by 1 stays the same.", "1 ರಿಂದ ಗುಣಿಸಿದರೆ ಅದೇ ಸಂಖ್ಯೆ ಸಿಗುತ್ತದೆ."),
                ]
            },
            {
                "id": "c03_math_ch06",
                "title": "Division & Equal Sharing",
                "title_kn": "ಭಾಗಾಕಾರ (Division)",
                "recap": "Division means sharing equally or repeated subtraction. It is the inverse of multiplication.",
                "recap_kn": "ಭಾಗಾಕಾರ ಎಂದರೆ ಸಮಾನವಾಗಿ ಹಂಚುವುದು ಅಥವಾ ಪುನರಾವರ್ತಿತ ವ್ಯವಕಲನ. ಇದು ಗುಣಾಕಾರದ ವಿರುದ್ಧ ಕ್ರಿಯೆ.",
                "terms": [
                    ("Dividend", "ಭಾಜ್ಯ", "The total number being divided.", "ಹಂಚಲಾಗುತ್ತಿರುವ ಒಟ್ಟು ಸಂಖ್ಯೆ."),
                    ("Divisor", "ಭಾಜಕ", "Number of equal parts or group size.", "ಭಾಗಿಸುವ ಸಂಖ್ಯೆ."),
                    ("Quotient", "ಭಾಗಲಬ್ಧ", "How many in each equal group.", "ಪ್ರತಿ ಗುಂಪಿನಲ್ಲಿ ಬರುವ ಸಂಖ್ಯೆ.")
                ],
                "formula": "Dividend ÷ Divisor = Quotient (e.g., 12 ÷ 4 = 3 because 4 × 3 = 12)",
                "formula_kn": "ಭಾಜ್ಯ ÷ ಭಾಜಕ = ಭಾಗಲಬ್ಧ (ಉದಾ: 12 ÷ 4 = 3 ಏಕೆಂದರೆ 4 × 3 = 12)",
                "widget": "mult_grid",
                "example": ("18 pencils shared equally among 3 friends -> 18 ÷ 3 = 6 pencils each.", "18 ಪೆನ್ಸಿಲ್‌ಗಳನ್ನು 3 ಸ್ನೇಹಿತರಿಗೆ ಸಮಾನವಾಗಿ ಹಂಚಿದರೆ -> 18 ÷ 3 = ತಲಾ 6 ಪೆನ್ಸಿಲ್‌ಗಳು."),
                "mistake": ("Confusing 12 ÷ 3 with 12 - 3.", "12 ÷ 3 ಅನ್ನು 12 - 3 ಎಂದು ಗೊಂದಲ ಮಾಡಿಕೊಳ್ಳುವುದು."),
                "quiz_seeds": [
                    ("What is 20 ÷ 5?", "20 ÷ 5 ಎಷ್ಟು?", ["4", "5", "15", "25"], 0, "5 times what number equals 20?", "5 ಅನ್ನು ಯಾವ ಸಂಖ್ಯೆಯಿಂದ ಗುಣಿಸಿದರೆ 20 ಬರುತ್ತದೆ?"),
                    ("Share 15 chocolates equally among 3 children. Each gets:", "15 ಚಾಕೊಲೇಟ್‌ಗಳನ್ನು 3 ಮಕ್ಕಳಿಗೆ ಸಮಾನವಾಗಿ ಹಂಚಿದರೆ ಪ್ರತಿ ಮಗುವಿಗೆ ಎಷ್ಟು ಸಿಗುತ್ತದೆ?", ["5", "3", "4", "12"], 0, "15 ÷ 3 = 5.", "15 ÷ 3 = 5."),
                    ("What is 9 ÷ 1?", "9 ÷ 1 ಎಷ್ಟು?", ["9", "1", "0", "8"], 0, "Dividing by 1 leaves the number unchanged.", "1 ರಿಂದ ಭಾಗಿಸಿದರೆ ಅದೇ ಸಂಖ್ಯೆ ಸಿಗುತ್ತದೆ."),
                    ("What is 7 ÷ 7?", "7 ÷ 7 ಎಷ್ಟು?", ["1", "7", "0", "14"], 0, "Any non-zero number divided by itself is 1.", "ಯಾವುದೇ ಸಂಖ್ಯೆಯನ್ನು ಅದೇ ಸಂಖ್ಯೆಯಿಂದ ಭಾಗಿಸಿದರೆ 1."),
                    ("If 6 × 4 = 24, then 24 ÷ 6 = ?", "6 × 4 = 24 ಆದರೆ, 24 ÷ 6 = ?", ["4", "6", "18", "30"], 0, "Use multiplication facts for division.", "ಭಾಗಾಕಾರಕ್ಕೆ ಗುಣಾಕಾರ ಮಗ್ಗಿ ಬಳಸಿ."),
                ]
            },
            {
                "id": "c03_math_ch07",
                "title": "Mental Arithmetic",
                "title_kn": "ಮಾನಸಿಕ ಲೆಕ್ಕಾಚಾರ (Mental Arithmetic)",
                "recap": "Add and subtract multiples of 10 and 100 quickly in your head by breaking numbers into tens and ones.",
                "recap_kn": "ಸಂಖ್ಯೆಗಳನ್ನು ಹತ್ತು ಮತ್ತು ಬಿಡಿಗಳಾಗಿ ವಿಭಜಿಸಿ ಮನಸ್ಸಿನಲ್ಲೇ ವೇಗವಾಗಿ ಕೂಡುವುದು ಮತ್ತು ಕಳೆಯುವುದು.",
                "terms": [
                    ("Rounding", "ಅಂದಾಜು ಮಾಡುವುದು", "Finding the nearest ten to estimate quickly.", "ವೇಗವಾಗಿ ಅಂದಾಜಿಸಲು ಹತ್ತಿರದ ಹತ್ತನ್ನು ಕಂಡುಹಿಡಿಯುವುದು."),
                    ("Skip Counting", "ಹಾರಿಸಿ ಎಣಿಸುವುದು", "Counting forward by 5s, 10s, or 100s.", "5, 10 ಅಥವಾ 100 ರಂತೆ ಮುಂದೆ ಎಣಿಸುವುದು.")
                ],
                "formula": "40 + 30 = 70 | 200 + 500 = 700 | 35 + 24 = (30+20) + (5+4) = 59",
                "formula_kn": "40 + 30 = 70 | 200 + 500 = 700 | 35 + 24 = (30+20) + (5+4) = 59",
                "widget": "number_line",
                "example": ("To add 43 + 25 mentally: 40+20=60, 3+5=8 -> 68.", "43 + 25 ಮನಸ್ಸಿನಲ್ಲೇ ಕೂಡಲು: 40+20=60, 3+5=8 -> 68."),
                "mistake": ("Miscounting zeros when adding multiples of 100.", "100 ರ ಗುಣಕಗಳನ್ನು ಕೂಡಿಸುವಾಗ ಸೊನ್ನೆಗಳನ್ನು ತಪ್ಪಾಗಿ ಎಣಿಸುವುದು."),
                "quiz_seeds": [
                    ("What is 50 + 40 mentally?", "50 + 40 ಮನಸ್ಸಿನಲ್ಲೇ ಎಷ್ಟು?", ["90", "80", "100", "54"], 0, "5 tens + 4 tens = 9 tens.", "5 ಹತ್ತು + 4 ಹತ್ತು = 9 ಹತ್ತು."),
                    ("What is 300 + 400?", "300 + 400 ಎಷ್ಟು?", ["700", "70", "600", "800"], 0, "3 hundreds + 4 hundreds = 7 hundreds.", "3 ನೂರು + 4 ನೂರು = 7 ನೂರು."),
                    ("What is 80 - 30?", "80 - 30 ಎಷ್ಟು?", ["50", "40", "60", "110"], 0, "8 tens - 3 tens = 5 tens.", "8 ಹತ್ತು - 3 ಹತ್ತು = 5 ಹತ್ತು."),
                    ("What is 23 + 14?", "23 + 14 ಎಷ್ಟು?", ["37", "36", "27", "47"], 0, "20+10=30 and 3+4=7.", "20+10=30 ಮತ್ತು 3+4=7."),
                    ("Skip count by 10s after 40, 50, 60: ___", "40, 50, 60 ನಂತರ 10 ರಂತೆ ಹಾರಿಸಿ ಎಣಿಸಿದರೆ ಬರುವ ಸಂಖ್ಯೆ:", ["70", "61", "80", "65"], 0, "Add 10 to 60.", "60 ಕ್ಕೆ 10 ಕೂಡಿರಿ."),
                ]
            },
            {
                "id": "c03_math_ch08",
                "title": "Fractions (Half, Quarter, Three-Quarters)",
                "title_kn": "ಭಿನ್ನರಾಶಿ ಸಂಖ್ಯೆಗಳು (Fractions)",
                "recap": "A fraction represents equal parts of a whole: 1/2 is half, 1/4 is one-quarter, and 3/4 is three-quarters.",
                "recap_kn": "ಭಿನ್ನರಾಶಿಯು ಒಂದು ಪೂರ್ಣ ವಸ್ತುವಿನ ಸಮಾನ ಭಾಗಗಳನ್ನು ತೋರಿಸುತ್ತದೆ: 1/2 ಎಂದರೆ ಅರ್ಧ, 1/4 ಎಂದರೆ ಕಾಲು, 3/4 ಎಂದರೆ ಮುಕ್ಕಾಲು.",
                "terms": [
                    ("Whole", "ಪೂರ್ಣ", "One complete object or group.", "ಒಂದು ಸಂಪೂರ್ಣ ವಸ್ತು."),
                    ("Half (1/2)", "ಅರ್ಧ (1/2)", "1 out of 2 equal parts.", "2 ಸಮಾನ ಭಾಗಗಳಲ್ಲಿ 1 ಭಾಗ."),
                    ("Quarter (1/4)", "ಕಾಲು (1/4)", "1 out of 4 equal parts.", "4 ಸಮಾನ ಭಾಗಗಳಲ್ಲಿ 1 ಭಾಗ.")
                ],
                "formula": "Fraction = Shaded Equal Parts / Total Equal Parts",
                "formula_kn": "ಭಿನ್ನರಾಶಿ = ಬಣ್ಣ ತುಂಬಿದ ಸಮಾನ ಭಾಗಗಳು / ಒಟ್ಟು ಸಮಾನ ಭಾಗಗಳು",
                "widget": "fraction",
                "example": ("Cutting a roti into 4 equal pieces and eating 1 piece means you ate 1/4 of the roti.", "ಒಂದು ರೊಟ್ಟಿಯನ್ನು 4 ಸಮಾನ ಭಾಗಗಳಾಗಿ ಕತ್ತರಿಸಿ 1 ಭಾಗ ತಿಂದರೆ 1/4 ಭಾಗ ತಿಂದಂತಾಗುತ್ತದೆ."),
                "mistake": ("Calling unequal parts halves or quarters.", "ಅಸಮಾನ ಭಾಗಗಳನ್ನು ಅರ್ಧ ಅಥವಾ ಕಾಲು ಎಂದು ಕರೆಯುವುದು."),
                "quiz_seeds": [
                    ("How many halves make one whole?", "ಎಷ್ಟು ಅರ್ಧಗಳು ಸೇರಿ ಒಂದು ಪೂರ್ಣವಾಗುತ್ತದೆ?", ["2", "4", "3", "1"], 0, "Two 1/2 parts make 1 whole.", "ಎರಡು 1/2 ಭಾಗಗಳು 1 ಪೂರ್ಣವಾಗುತ್ತವೆ."),
                    ("Which fraction represents one-quarter?", "ಕಾಲು ಭಾಗವನ್ನು ತೋರಿಸುವ ಭಿನ್ನರಾಶಿ ಯಾವುದು?", ["1/4", "1/2", "3/4", "1/3"], 0, "1 out of 4 equal parts.", "4 ಸಮಾನ ಭಾಗಗಳಲ್ಲಿ 1 ಭಾಗ."),
                    ("In 3/4, the bottom number 4 is called the:", "3/4 ರಲ್ಲಿ ಕೆಳಗಿನ ಸಂಖ್ಯೆ 4 ಅನ್ನು ಏನೆಂದು ಕರೆಯುತ್ತಾರೆ?", ["Denominator", "Numerator", "Whole", "Sum"], 0, "Bottom number shows total equal parts.", "ಕೆಳಗಿನ ಸಂಖ್ಯೆಯು ಒಟ್ಟು ಸಮಾನ ಭಾಗಗಳನ್ನು ತೋರಿಸುತ್ತದೆ."),
                    ("If 1 out of 2 equal parts is shaded, the fraction is:", "2 ಸಮಾನ ಭಾಗಗಳಲ್ಲಿ 1 ಭಾಗಕ್ಕೆ ಬಣ್ಣ ತುಂಬಿದ್ದರೆ ಭಿನ್ನರಾಶಿ:", ["1/2", "2/1", "1/4", "3/4"], 0, "1 shaded over 2 total parts.", "ಒಟ್ಟು 2 ಭಾಗಗಳಲ್ಲಿ 1 ಭಾಗ."),
                    ("Three-quarters is written as:", "ಮುಕ್ಕಾಲು ಭಾಗವನ್ನು ಹೇಗೆ ಬರೆಯುತ್ತಾರೆ?", ["3/4", "1/4", "1/2", "4/3"], 0, "3 parts out of 4.", "4 ರಲ್ಲಿ 3 ಭಾಗಗಳು."),
                ]
            },
            {
                "id": "c03_math_ch09",
                "title": "Money (Rupees and Paise)",
                "title_kn": "ಹಣ (Money)",
                "recap": "Indian currency uses Rupees (₹) and Paise (p). 1 Rupee equals 100 Paise.",
                "recap_kn": "ಭಾರತೀಯ ಕರೆನ್ಸಿಯಲ್ಲಿ ರೂಪಾಯಿ (₹) ಮತ್ತು ಪೈಸೆ (p) ಬಳಸುತ್ತಾರೆ. 1 ರೂಪಾಯಿ = 100 ಪೈಸೆ.",
                "terms": [
                    ("Rupee (₹)", "ರೂಪಾಯಿ (₹)", "Main unit of Indian currency.", "ಭಾರತೀಯ ಹಣದ ಮುಖ್ಯ ಘಟಕ."),
                    ("Paise (p)", "ಪೈಸೆ", "Smaller unit; 100 paise = 1 Rupee.", "ಚಿಕ್ಕ ಘಟಕ; 100 ಪೈಸೆ = 1 ರೂಪಾಯಿ.")
                ],
                "formula": "₹1 = 100 paise | ₹5 = 500 paise",
                "formula_kn": "₹1 = 100 ಪೈಸೆ | ₹5 = 500 ಪೈಸೆ",
                "widget": "number_line",
                "example": ("Buying a ₹15 notebook and ₹5 pen costs ₹20 total.", "₹15 ಪುಸ್ತಕ ಮತ್ತು ₹5 ಪೆನ್ನು ಕೊಂಡರೆ ಒಟ್ಟು ₹20 ಆಗುತ್ತದೆ."),
                "mistake": ("Thinking 1 Rupee equals 10 Paise instead of 100 Paise.", "1 ರೂಪಾಯಿ = 100 ಪೈಸೆ ಬದಲಿಗೆ 10 ಪೈಸೆ ಎಂದು ಭಾವಿಸುವುದು."),
                "quiz_seeds": [
                    ("How many paise make 1 Rupee?", "ಎಷ್ಟು ಪೈಸೆಗಳು ಸೇರಿ 1 ರೂಪಾಯಿ ಆಗುತ್ತದೆ?", ["100 paise", "10 paise", "50 paise", "1000 paise"], 0, "1 Rupee = 100 paise.", "1 ರೂಪಾಯಿ = 100 ಪೈಸೆ."),
                    ("Two ₹50 notes equal:", "ಎರಡು ₹50 ನೋಟುಗಳು ಎಷ್ಟಕ್ಕೆ ಸಮ?", ["₹100", "₹50", "₹200", "₹150"], 0, "50 + 50 = 100.", "50 + 50 = 100."),
                    ("A pencil costs ₹7. If you give ₹10, what change do you get?", "ಒಂದು ಪೆನ್ಸಿಲ್ ಬೆಲೆ ₹7. ನೀವು ₹10 ಕೊಟ್ಟರೆ ಎಷ್ಟು ಚಿಲ್ಲರೆ ಸಿಗುತ್ತದೆ?", ["₹3", "₹7", "₹17", "₹2"], 0, "10 - 7 = 3.", "10 - 7 = 3."),
                    ("₹20 + ₹10 + ₹5 = ?", "₹20 + ₹10 + ₹5 = ?", ["₹35", "₹25", "₹30", "₹40"], 0, "Add all three amounts.", "ಮೂರು ಮೊತ್ತಗಳನ್ನು ಕೂಡಿರಿ."),
                    ("Which coin has the highest value among ₹1, ₹2, ₹5, ₹10?", "₹1, ₹2, ₹5, ₹10 ನಾಣ್ಯಗಳಲ್ಲಿ ಅತಿ ಹೆಚ್ಚು ಮೌಲ್ಯದ್ದು ಯಾವುದು?", ["₹10", "₹5", "₹2", "₹1"], 0, "10 is the largest number.", "10 ಅತಿ ದೊಡ್ಡ ಸಂಖ್ಯೆ."),
                ]
            },
            {
                "id": "c03_math_ch10",
                "title": "Measurements (Length, Weight, Time)",
                "title_kn": "ಅಳತೆಗಳು - ಉದ್ದ, ತೂಕ, ಕಾಲ (Measurements)",
                "recap": "Length is measured in cm/m, weight in g/kg, and time on a clock in hours and minutes.",
                "recap_kn": "ಉದ್ದವನ್ನು ಸೆಂ.ಮೀ/ಮೀಟರ್‌ನಲ್ಲಿ, ತೂಕವನ್ನು ಗ್ರಾಂ/ಕೆ.ಜಿ ಯಲ್ಲಿ ಮತ್ತು ಸಮಯವನ್ನು ಗಂಟೆ/ನಿಮಿಷಗಳಲ್ಲಿ ಅಳೆಯುತ್ತಾರೆ.",
                "terms": [
                    ("Length", "ಉದ್ದ", "1 metre (m) = 100 centimetres (cm).", "1 ಮೀಟರ್ = 100 ಸೆಂಟಿಮೀಟರ್."),
                    ("Weight", "ತೂಕ", "1 kilogram (kg) = 1000 grams (g).", "1 ಕಿಲೋಗ್ರಾಂ = 1000 ಗ್ರಾಂ."),
                    ("Time", "ಕಾಲ", "1 hour = 60 minutes; 1 day = 24 hours.", "1 ಗಂಟೆ = 60 ನಿಮಿಷ; 1 ದಿನ = 24 ಗಂಟೆ.")
                ],
                "formula": "1 m = 100 cm | 1 kg = 1000 g | 1 hour = 60 min",
                "formula_kn": "1 ಮೀ = 100 ಸೆಂ.ಮೀ | 1 ಕೆ.ಜಿ = 1000 ಗ್ರಾಂ | 1 ಗಂಟೆ = 60 ನಿಮಿಷ",
                "widget": "number_line",
                "example": ("A pencil is measured in cm, while a classroom length is measured in metres.", "ಪೆನ್ಸಿಲ್ ಉದ್ದವನ್ನು ಸೆಂ.ಮೀ ನಲ್ಲಿ ಮತ್ತು ತರಗತಿಯ ಉದ್ದವನ್ನು ಮೀಟರ್‌ನಲ್ಲಿ ಅಳೆಯುತ್ತಾರೆ."),
                "mistake": ("Reading the minute hand as the hour hand on an analog clock.", "ಗಡಿಯಾರದಲ್ಲಿ ನಿಮಿಷದ ಮುಳ್ಳನ್ನು ಗಂಟೆಯ ಮುಳ್ಳು ಎಂದು ಓದುವುದು."),
                "quiz_seeds": [
                    ("How many centimetres are in 1 metre?", "1 ಮೀಟರ್‌ನಲ್ಲಿ ಎಷ್ಟು ಸೆಂಟಿಮೀಟರ್‌ಗಳಿವೆ?", ["100 cm", "10 cm", "1000 cm", "50 cm"], 0, "1 m = 100 cm.", "1 ಮೀ = 100 ಸೆಂ.ಮೀ."),
                    ("How many grams make 1 kilogram?", "ಎಷ್ಟು ಗ್ರಾಂಗಳು ಸೇರಿ 1 ಕಿಲೋಗ್ರಾಂ ಆಗುತ್ತದೆ?", ["1000 g", "100 g", "500 g", "10 g"], 0, "1 kg = 1000 g.", "1 ಕೆ.ಜಿ = 1000 ಗ್ರಾಂ."),
                    ("How many minutes are in 1 hour?", "1 ಗಂಟೆಯಲ್ಲಿ ಎಷ್ಟು ನಿಮಿಷಗಳಿವೆ?", ["60 minutes", "30 minutes", "24 minutes", "100 minutes"], 0, "A clock has 60 minutes in one full circle.", "ಗಡಿಯಾರದಲ್ಲಿ ಒಂದು ಪೂರ್ಣ ಸುತ್ತಿಗೆ 60 ನಿಮಿಷಗಳು."),
                    ("Which unit is best to weigh a bag of rice?", "ಒಂದು ಚೀಲ ಅಕ್ಕಿಯನ್ನು ತೂಕ ಮಾಡಲು ಸೂಕ್ತ ಘಟಕ ಯಾವುದು?", ["Kilogram (kg)", "Centimetre (cm)", "Minute", "Litre"], 0, "Heavy solids use kg.", "ಭಾರವಾದ ವಸ್ತುಗಳಿಗೆ ಕೆ.ಜಿ ಬಳಸುತ್ತಾರೆ."),
                    ("How many days are there in 1 week?", "1 ವಾರದಲ್ಲಿ ಎಷ್ಟು ದಿನಗಳಿವೆ?", ["7 days", "5 days", "12 days", "30 days"], 0, "Sunday to Saturday = 7 days.", "ಭಾನುವಾರದಿಂದ ಶನಿವಾರದವರೆಗೆ 7 ದಿನಗಳು."),
                ]
            },
            {
                "id": "c03_math_ch11",
                "title": "Data Handling",
                "title_kn": "ದತ್ತಾಂಶ ನಿರ್ವಹಣೆ (Data Handling)",
                "recap": "Data handling collects, organizes, and reads information using tally marks and pictographs.",
                "recap_kn": "ದತ್ತಾಂಶ ನಿರ್ವಹಣೆಯು ಮಾಹಿತಿಯನ್ನು ಸಂಗ್ರಹಿಸಿ, ತಾಳೆ ಗುರುತು (tally) ಮತ್ತು ಚಿತ್ರನಕ್ಷೆಗಳ ಮೂಲಕ ತೋರಿಸುತ್ತದೆ.",
                "terms": [
                    ("Data", "ದತ್ತಾಂಶ", "Collection of facts or numbers.", "ಮಾಹಿತಿ ಅಥವಾ ಸಂಖ್ಯೆಗಳ ಸಂಗ್ರಹ."),
                    ("Pictograph", "ಚಿತ್ರನಕ್ಷೆ", "Using pictures/symbols to show counts.", "ಸಂಖ್ಯೆಗಳನ್ನು ತೋರಿಸಲು ಚಿತ್ರಗಳನ್ನು ಬಳಸುವುದು.")
                ],
                "formula": "Total Items = Sum of all category counts",
                "formula_kn": "ಒಟ್ಟು ವಸ್ತುಗಳು = ಎಲ್ಲಾ ವರ್ಗಗಳ ಎಣಿಕೆಯ ಮೊತ್ತ",
                "widget": "bar_chart",
                "example": ("If 🍎🍎🍎 = 3 apples and 🍌🍌🍌🍌🍌 = 5 bananas, bananas are more by 2.", "🍎🍎🍎 = 3 ಸೇಬು ಮತ್ತು 🍌🍌🍌🍌🍌 = 5 ಬಾಳೆಹಣ್ಣು ಆದರೆ, ಬಾಳೆಹಣ್ಣು 2 ಹೆಚ್ಚು ಇವೆ."),
                "mistake": ("Forgetting to check the key (if 1 picture = 1 item or 2 items).", "ಚಿತ್ರನಕ್ಷೆಯಲ್ಲಿ ಒಂದು ಚಿತ್ರ ಎಷ್ಟು ವಸ್ತುಗಳಿಗೆ ಸಮ ಎಂಬ ಸೂಚಿಯನ್ನು ನೋಡಲು ಮರೆಯುವುದು."),
                "quiz_seeds": [
                    ("In a fruit chart: Mango = 6, Apple = 4, Banana = 8. Which fruit is most popular?", "ಹಣ್ಣಿನ ಪಟ್ಟಿಯಲ್ಲಿ: ಮಾವು = 6, ಸೇಬು = 4, ಬಾಳೆಹಣ್ಣು = 8. ಯಾವುದು ಅತಿ ಹೆಚ್ಚು?", ["Banana", "Mango", "Apple", "Equal"], 0, "8 is the highest count.", "8 ಅತಿ ಹೆಚ್ಚಿನ ಸಂಖ್ಯೆಯಾಗಿದೆ."),
                    ("How many total fruits are in Mango=6, Apple=4, Banana=8?", "ಮಾವು=6, ಸೇಬು=4, ಬಾಳೆಹಣ್ಣು=8 ಆದರೆ ಒಟ್ಟು ಹಣ್ಣುಗಳೆಷ್ಟು?", ["18", "14", "16", "20"], 0, "6 + 4 + 8 = 18.", "6 + 4 + 8 = 18."),
                    ("What does a pictograph use to show data?", "ದತ್ತಾಂಶವನ್ನು ತೋರಿಸಲು ಚಿತ್ರನಕ್ಷೆ ಏನನ್ನು ಬಳಸುತ್ತದೆ?", ["Pictures/Symbols", "Only long paragraphs", "Audio only", "Blank pages"], 0, "Picto means picture.", "ಚಿತ್ರನಕ್ಷೆಯು ಚಿತ್ರಗಳನ್ನು ಬಳಸುತ್ತದೆ."),
                    ("If 1 star ★ = 2 books, how many books do ★★★ represent?", "1 ನಕ್ಷತ್ರ ★ = 2 ಪುಸ್ತಕಗಳಾದರೆ, ★★★ ಎಷ್ಟು ಪುಸ್ತಕಗಳು?", ["6", "3", "4", "8"], 0, "3 × 2 = 6.", "3 × 2 = 6."),
                    ("Which fruit has the fewest in Mango=6, Apple=4, Banana=8?", "ಮಾವು=6, ಸೇಬು=4, ಬಾಳೆಹಣ್ಣು=8 ರಲ್ಲಿ ಅತಿ ಕಡಿಮೆ ಯಾವುದು?", ["Apple", "Mango", "Banana", "None"], 0, "4 is the smallest number.", "4 ಅತಿ ಚಿಕ್ಕ ಸಂಖ್ಯೆಯಾಗಿದೆ."),
                ]
            },
            {
                "id": "c03_math_ch12",
                "title": "Patterns",
                "title_kn": "ನಮೂನೆಗಳು (Patterns)",
                "recap": "Patterns follow a repeating or growing rule using shapes, colours, or numbers.",
                "recap_kn": "ನಮೂನೆಗಳು ಆಕೃತಿಗಳು, ಬಣ್ಣಗಳು ಅಥವಾ ಸಂಖ್ಯೆಗಳಲ್ಲಿ ಪುನರಾವರ್ತಿತ ಅಥವಾ ಬೆಳೆಯುವ ನಿಯಮವನ್ನು ಅನುಸರಿಸುತ್ತವೆ.",
                "terms": [
                    ("Rule", "ನಿಯಮ", "The repeating or growing step in a pattern.", "ನಮೂನೆಯಲ್ಲಿ ಪುನರಾವರ್ತನೆಯಾಗುವ ಕ್ರಮ."),
                    ("Number Pattern", "ಸಂಖ್ಯಾ ನಮೂನೆ", "Sequence like 2, 4, 6, 8 (+2 rule).", "2, 4, 6, 8 (+2 ನಿಯಮ) ನಂತಹ ಕ್ರಮ.")
                ],
                "formula": "Identify the change between consecutive terms (e.g., +2, +5, or ABAB)",
                "formula_kn": "ಪಕ್ಕದ ಪದಗಳ ನಡುವಿನ ವ್ಯತ್ಯಾಸವನ್ನು ಕಂಡುಹಿಡಿಯಿರಿ (ಉದಾ: +2, +5, ಅಥವಾ ABAB)",
                "widget": "pattern",
                "example": ("5, 10, 15, 20, ___ -> Rule is +5, so next is 25.", "5, 10, 15, 20, ___ -> ನಿಯಮ +5, ಆದ್ದರಿಂದ ಮುಂದಿನದು 25."),
                "mistake": ("Looking only at the first item instead of checking the rule across 3 items.", "ಮೊದಲ 3 ಅಂಶಗಳನ್ನು ಗಮನಿಸದೆ ಮುಂದಿನದನ್ನು ಊಹಿಸುವುದು."),
                "quiz_seeds": [
                    ("Complete the pattern: 2, 4, 6, 8, ___", "ನಮೂನೆ ಪೂರ್ಣಗೊಳಿಸಿ: 2, 4, 6, 8, ___", ["10", "9", "12", "11"], 0, "Add 2 each time.", "ಪ್ರತಿ ಬಾರಿ 2 ಕೂಡಿರಿ."),
                    ("Complete: ▲ ● ▲ ● ▲ ___", "ಪೂರ್ಣಗೊಳಿಸಿ: ▲ ● ▲ ● ▲ ___", ["●", "▲", "■", "★"], 0, "Triangle and circle alternate.", "ತ್ರಿಭುಜ ಮತ್ತು ವೃತ್ತ ಪರ್ಯಾಯವಾಗಿ ಬರುತ್ತವೆ."),
                    ("Complete: 10, 20, 30, ___, 50", "ಪೂರ್ಣಗೊಳಿಸಿ: 10, 20, 30, ___, 50", ["40", "35", "45", "60"], 0, "Add 10 each step.", "ಪ್ರತಿ ಹಂತದಲ್ಲಿ 10 ಕೂಡಿರಿ."),
                    ("What is the rule in 25, 20, 15, 10?", "25, 20, 15, 10 ರಲ್ಲಿರುವ ನಿಯಮ ಯಾವುದು?", ["Subtract 5", "Add 5", "Multiply by 2", "Add 10"], 0, "Numbers decrease by 5.", "ಸಂಖ್ಯೆಗಳು 5 ರಷ್ಟು ಕಡಿಮೆಯಾಗುತ್ತಿವೆ."),
                    ("Complete: A, B, C, A, B, ___", "ಪೂರ್ಣಗೊಳಿಸಿ: A, B, C, A, B, ___", ["C", "A", "B", "D"], 0, "The unit ABC repeats.", "ABC ಗುಂಪು ಪುನರಾವರ್ತನೆಯಾಗುತ್ತದೆ."),
                ]
            }
        ]
    },
    {
        "id": "c03_evs",
        "name": "Environmental Studies",
        "name_kn": "ಪರಿಸರ ಅಧ್ಯಯನ (EVS)",
        "icon_name": "eco",
        "color_hex": "#16A34A",
        "order_index": 2,
        "chapters": [
            {
                "id": "c03_evs_ch01",
                "title": "A Day in the Garden & Green Wealth",
                "title_kn": "ತೋಟದಲ್ಲಿ ಒಂದು ದಿನ ಮತ್ತು ಹಸಿರು ಸಿರಿ (Plants & Trees)",
                "recap": "Plants have roots, stem, leaves, flowers, and fruits. Trees, shrubs, herbs, and creepers keep Earth green and give us food and oxygen.",
                "recap_kn": "ಸಸ್ಯಗಳಿಗೆ ಬೇರು, ಕಾಂಡ, ಎಲೆ, ಹೂವು ಮತ್ತು ಹಣ್ಣುಗಳಿವೆ. ಮರ, ಪೊದೆ, ಸಸಿ ಮತ್ತು ಬಳ್ಳಿಗಳು ನಮಗೆ ಆಹಾರ ಮತ್ತು ಆಮ್ಲಜನಕ ನೀಡುತ್ತವೆ.",
                "terms": [
                    ("Roots", "ಬೇರು", "Absorb water and minerals from soil.", "ಮಣ್ಣಿನಿಂದ ನೀರು ಮತ್ತು ಲವಣಗಳನ್ನು ಹೀರುತ್ತವೆ."),
                    ("Herbs", "ಸಸಿಗಳು", "Small plants with soft green stems.", "ಮೃದುವಾದ ಹಸಿರು ಕಾಂಡವಿರುವ ಚಿಕ್ಕ ಸಸ್ಯಗಳು."),
                    ("Trees", "ಮರಗಳು", "Tall plants with thick woody trunks.", "ದಪ್ಪನೆಯ ಕಾಂಡವಿರುವ ಎತ್ತರದ ಸಸ್ಯಗಳು.")
                ],
                "formula": "Plant = Roots + Stem + Leaves + Flowers + Fruits",
                "formula_kn": "ಸಸ್ಯ = ಬೇರು + ಕಾಂಡ + ಎಲೆ + ಹೂವು + ಹಣ್ಣು",
                "widget": "plant_parts",
                "example": ("Mango is a big tree, rose is a shrub, and tulsi is a herb.", "ಮಾವಿನ ಮರ ದೊಡ್ಡ ಮರ, ಗುಲಾಬಿ ಪೊದೆ, ತುಳಸಿ ಚಿಕ್ಕ ಸಸ್ಯ (ಗಿಡಮೂಲಿಕೆ)."),
                "mistake": ("Thinking roots only hold the plant without absorbing water.", "ಬೇರುಗಳು ಕೇವಲ ಆಧಾರ ನೀಡುತ್ತವೆ, ನೀರು ಹೀರುವುದಿಲ್ಲ ಎಂದು ಭಾವಿಸುವುದು."),
                "quiz_seeds": [
                    ("Which part of the plant absorbs water from the soil?", "ಸಸ್ಯದ ಯಾವ ಭಾಗವು ಮಣ್ಣಿನಿಂದ ನೀರನ್ನು ಹೀರುತ್ತದೆ?", ["Roots", "Flower", "Fruit", "Seed"], 0, "Roots grow underground.", "ಬೇರುಗಳು ಮಣ್ಣಿನ ಒಳಗೆ ಬೆಳೆಯುತ್ತವೆ."),
                    ("Which is a tall woody plant?", "ಎತ್ತರವಾದ ಗಟ್ಟಿ ಕಾಂಡವಿರುವ ಸಸ್ಯ ಯಾವುದು?", ["Banyan Tree", "Coriander", "Mint", "Grass"], 0, "Trees have thick trunks.", "ಮರಗಳಿಗೆ ದಪ್ಪನೆಯ ಕಾಂಡವಿರುತ್ತದೆ."),
                    ("Which part makes food for the plant?", "ಸಸ್ಯಕ್ಕೆ ಆಹಾರ ತಯಾರಿಸುವ ಭಾಗ ಯಾವುದು?", ["Green Leaf", "Root", "Bark", "Thorn"], 0, "Leaves use sunlight to make food.", "ಎಲೆಗಳು ಸೂರ್ಯನ ಬೆಳಕಿನಲ್ಲಿ ಆಹಾರ ತಯಾರಿಸುತ್ತವೆ."),
                    ("Watermelon grows on a:", "ಕಲ್ಲಂಗಡಿ ಯಾವ ಬಗೆಯ ಸಸ್ಯದಲ್ಲಿ ಬೆಳೆಯುತ್ತದೆ?", ["Creeper", "Tall tree", "Thorny cactus", "Water lily"], 0, "Heavy fruits spread along the ground.", "ಭಾರವಾದ ಹಣ್ಣುಗಳು ನೆಲದ ಮೇಲೆ ಹರಡುವ ಬಳ್ಳಿಯಲ್ಲಿ ಬೆಳೆಯುತ್ತವೆ."),
                    ("Why should we plant more trees?", "ನಾವು ಹೆಚ್ಚು ಮರಗಳನ್ನು ಏಕೆ ನೆಡಬೇಕು?", ["They give oxygen, shade, and fruits", "They block all rain", "They waste soil", "They make air dirty"], 0, "Trees keep the environment healthy.", "ಮರಗಳು ಪರಿಸರವನ್ನು ಆರೋಗ್ಯಕರವಾಗಿಡುತ್ತವೆ."),
                ]
            },
            {
                "id": "c03_evs_ch02",
                "title": "Animals, Birds & Insects",
                "title_kn": "ಗೂಬಕ್ಕನ ನ್ಯಾಯ - ಪ್ರಾಣಿ ಮತ್ತು ಪಕ್ಷಿಗಳು (Animals & Birds)",
                "recap": "Animals live on land, in water, or both. Birds have wings and beaks; insects have 6 legs.",
                "recap_kn": "ಪ್ರಾಣಿಗಳು ನೆಲದಲ್ಲಿ, ನೀರಿನಲ್ಲಿ ಅಥವಾ ಎರಡರಲ್ಲೂ ವಾಸಿಸುತ್ತವೆ. ಪಕ್ಷಿಗಳಿಗೆ ರೆಕ್ಕೆ ಮತ್ತು ಕೊಕ್ಕು ಇವೆ; ಕೀಟಗಳಿಗೆ 6 ಕಾಲುಗಳಿವೆ.",
                "terms": [
                    ("Herbivore", "ಸಸ್ಯಾಹಾರಿ", "Animal that eats only plants (Cow, Deer).", "ಸಸ್ಯಗಳನ್ನು ಮಾತ್ರ ತಿನ್ನುವ ಪ್ರಾಣಿ (ಹಸು, ಜಿಂಕೆ)."),
                    ("Carnivore", "ಮಾಂಸಾಹಾರಿ", "Animal that eats other animals (Lion, Tiger).", "ಮಾಂಸ ತಿನ್ನುವ ಪ್ರಾಣಿ (ಸಿಂಹ, ಹುಲಿ)."),
                    ("Habitat", "ವಾಸಸ್ಥಾನ", "Natural home of a living being.", "ಜೀವಿಗಳ ನೈಸರ್ಗಿಕ ವಾಸಸ್ಥಳ.")
                ],
                "formula": "Domestic Animals (Cow, Dog) vs Wild Animals (Lion, Elephant)",
                "formula_kn": "ಸಾಕು ಪ್ರಾಣಿಗಳು (ಹಸು, ನಾಯಿ) vs ಕಾಡು ಪ್ರಾಣಿಗಳು (ಸಿಂಹ, ಆನೆ)",
                "widget": "classify",
                "example": ("A frog is an amphibian—it can live both on land and in water.", "ಕಪ್ಪೆಯು ನೆಲ ಮತ್ತು ನೀರು ಎರಡರಲ್ಲೂ ವಾಸಿಸಬಲ್ಲದು."),
                "mistake": ("Thinking bats or penguins are not animals, or thinking spiders (8 legs) are insects (6 legs).", "ಕೀಟಗಳಿಗೆ 6 ಕಾಲುಗಳಿರುತ್ತವೆ ಎಂಬುದನ್ನು ಮರೆಯುವುದು."),
                "quiz_seeds": [
                    ("Which is a domestic animal?", "ಸಾಕು ಪ್ರಾಣಿ ಯಾವುದು?", ["Cow", "Tiger", "Fox", "Wolf"], 0, "Farmers keep cows at home.", "ರೈತರು ಹಸುಗಳನ್ನು ಮನೆಯಲ್ಲಿ ಸಾಕುತ್ತಾರೆ."),
                    ("How many legs does an insect like an ant have?", "ಇರುವೆಯಂತಹ ಕೀಟಕ್ಕೆ ಎಷ್ಟು ಕಾಲುಗಳಿರುತ್ತವೆ?", ["6 legs", "4 legs", "2 legs", "8 legs"], 0, "All insects have 6 legs.", "ಎಲ್ಲಾ ಕೀಟಗಳಿಗೆ 6 ಕಾಲುಗಳಿವೆ."),
                    ("Which bird is active mostly at night?", "ರಾತ್ರಿ ವೇಳೆ ಹೆಚ್ಚು ಚಟುವಟಿಕೆಯಿಂದ ಇರುವ ಪಕ್ಷಿ ಯಾವುದು?", ["Owl", "Sparrow", "Pigeon", "Peacock"], 0, "Think of 'Goobakkana Nyaya' (Owl).", "'ಗೂಬಕ್ಕನ ನ್ಯಾಯ' ಪಾಠದ ಗೂಬೆಯನ್ನು ನೆನಪಿಸಿಕೊಳ್ಳಿ."),
                    ("Which animal lives in water and breathes through gills?", "ನೀರಿನಲ್ಲಿ ವಾಸಿಸಿ ಕಿವಿರುಗಳ ಮೂಲಕ ಉಸಿರಾಡುವ ಪ್ರಾಣಿ:", ["Fish", "Goat", "Crow", "Monkey"], 0, "Fish swim in rivers and ponds.", "ಮೀನು ನದಿ ಮತ್ತು ಕೆರೆಗಳಲ್ಲಿ ಈಜುತ್ತದೆ."),
                    ("A cow eats grass, so it is a:", "ಹಸು ಹುಲ್ಲು ತಿನ್ನುತ್ತದೆ, ಆದ್ದರಿಂದ ಅದು:", ["Herbivore", "Carnivore", "Insect", "Bird"], 0, "Plant-eaters are herbivores.", "ಸಸ್ಯ ತಿನ್ನುವವು ಸಸ್ಯಾಹಾರಿಗಳು."),
                ]
            },
            {
                "id": "c03_evs_ch03",
                "title": "Water Cycle & World of Water",
                "title_kn": "ಹನಿ ಹೇಳಿದ ಕಥೆ ಮತ್ತು ನೀರಿನ ಸಂಸಾರ (Water)",
                "recap": "Sun heats water into vapour (evaporation), forms clouds (condensation), and falls as rain. Never waste water!",
                "recap_kn": "ಸೂರ್ಯನ ಶಾಖದಿಂದ ನೀರು ಆವಿಯಾಗಿ ಮೋಡವಾಗಿ ಮಳೆಯಾಗಿ ಸುರಿಯುತ್ತದೆ. ನೀರನ್ನು ವ್ಯರ್ಥ ಮಾಡಬಾರದು!",
                "terms": [
                    ("Evaporation", "ಬಾಷ್ಪೀಭವನ", "Water turning into vapour by heat.", "ಬಿಸಿಯಿಂದ ನೀರು ಆವಿಯಾಗುವುದು."),
                    ("Condensation", "ಸಾಂದ್ರೀಕರಣ", "Vapour cooling into water droplets/clouds.", "ಆವಿ ತಣ್ಣಗಾಗಿ ನೀರಿನ ಹನಿ/ಮೋಡವಾಗುವುದು.")
                ],
                "formula": "Sun Heat -> Water Vapour -> Clouds -> Rain",
                "formula_kn": "ಸೂರ್ಯನ ಶಾಖ -> ನೀರಾವಿ -> ಮೋಡ -> ಮಳೆ",
                "widget": "water_cycle",
                "example": ("Wet clothes dry in the sun because water evaporates into the air.", "ಬಿಸಿಲಿನಲ್ಲಿ ಒದ್ದೆ ಬಟ್ಟೆಗಳು ಒಣಗಲು ನೀರು ಆವಿಯಾಗುವುದೇ ಕಾರಣ."),
                "mistake": ("Thinking rain comes from empty sky without evaporation.", "ನೀರು ಆವಿಯಾಗದೆ ಮಳೆ ಸುಮ್ಮನೆ ಬರುತ್ತದೆ ಎಂದು ಭಾವಿಸುವುದು."),
                "quiz_seeds": [
                    ("What is the main natural source of water on Earth?", "ಭೂಮಿಯ ಮೇಲಿನ ನೀರಿನ ಮುಖ್ಯ ನೈಸರ್ಗಿಕ ಮೂಲ ಯಾವುದು?", ["Rain", "Tap", "Bottle", "Tank"], 0, "Rain fills rivers, lakes, and wells.", "ಮಳೆಯು ನದಿ, ಕೆರೆ ಮತ್ತು ಬಾವಿಗಳನ್ನು ತುಂಬಿಸುತ್ತದೆ."),
                    ("When sun heats river water, it turns into:", "ಸೂರ್ಯನ ಬಿಸಿಯಿಂದ ನದಿಯ ನೀರು ಏನಾಗುತ್ತದೆ?", ["Water vapour", "Ice", "Soil", "Stone"], 0, "Liquid becomes gas/vapour.", "ದ್ರವವು ಆವಿಯಾಗುತ್ತದೆ."),
                    ("Which habit saves water?", "ನೀರನ್ನು ಉಳಿಸುವ ಒಳ್ಳೆಯ ಅಭ್ಯಾಸ ಯಾವುದು?", ["Closing tap while brushing", "Leaving tap open", "Wasting drinking water", "Polluting ponds"], 0, "Turn off taps when not in use.", "ಬಳಸದಿದ್ದಾಗ ನಲ್ಲಿಯನ್ನು ಮುಚ್ಚಿ."),
                    ("Boiling water helps kill:", "ನೀರನ್ನು ಕುದಿಸುವುದರಿಂದ ಏನು ನಾಶವಾಗುತ್ತದೆ?", ["Germs", "Oxygen", "Minerals", "Taste"], 0, "Boiling makes water safe to drink.", "ಕುದಿಸುವುದರಿಂದ ನೀರು ಕುಡಿಯಲು ಸುರಕ್ಷಿತವಾಗುತ್ತದೆ."),
                    ("Clouds are made of tiny:", "ಮೋಡಗಳು ಯಾವುದರಿಂದ ಮಾಡಲ್ಪಟ್ಟಿವೆ?", ["Water droplets", "Cotton", "Smoke", "Sand"], 0, "Vapour cools high in the sky.", "ಆಕಾಶದಲ್ಲಿ ಆವಿ ತಣ್ಣಗಾಗಿ ನೀರಿನ ಹನಿಗಳಾಗುತ್ತವೆ."),
                ]
            },
            {
                "id": "c03_evs_ch04",
                "title": "Food Variety & Kitchen",
                "title_kn": "ಆಹಾರ ವೈವಿಧ್ಯ ಮತ್ತು ಅಡುಗೆ ಮನೆ (Food & Kitchen)",
                "recap": "Food gives us energy, helps us grow, and protects us from diseases. Clean cooking and balanced meals keep us healthy.",
                "recap_kn": "ಆಹಾರವು ನಮಗೆ ಶಕ್ತಿ, ಬೆಳವಣಿಗೆ ಮತ್ತು ರೋಗನಿರೋಧಕ ಶಕ್ತಿ ನೀಡುತ್ತದೆ. ಸ್ವಚ್ಛ ಅಡುಗೆ ಮತ್ತು ಸಮತೋಲಿತ ಆಹಾರ ಆರೋಗ್ಯಕ್ಕೆ ಮುಖ್ಯ.",
                "terms": [
                    ("Energy Food", "ಶಕ್ತಿ ನೀಡುವ ಆಹಾರ", "Rice, ragi, wheat, jaggery.", "ಅಕ್ಕಿ, ರಾಗಿ, ಗೋಧಿ, ಬೆಲ್ಲ."),
                    ("Protective Food", "ರಕ್ಷಣೆ ನೀಡುವ ಆಹಾರ", "Fruits and green vegetables.", "ಹಣ್ಣುಗಳು ಮತ್ತು ಹಸಿರು ತರಕಾರಿಗಳು.")
                ],
                "formula": "Healthy Plate = Grains + Pulses + Vegetables + Fruits + Water",
                "formula_kn": "ಆರೋಗ್ಯಕರ ಊಟ = ಧಾನ್ಯ + ಬೇಳೆ + ತರಕಾರಿ + ಹಣ್ಣು + ನೀರು",
                "widget": "classify",
                "example": ("Ragi mudde and dal give both energy and protein for growing children.", "ರಾಗಿ ಮುದ್ದೆ ಮತ್ತು ಬೇಳೆ ಸಾರು ಬೆಳೆಯುವ ಮಕ್ಕಳಿಗೆ ಶಕ್ತಿ ಮತ್ತು ಪ್ರೋಟೀನ್ ನೀಡುತ್ತವೆ."),
                "mistake": ("Eating only chips/sweets instead of fresh home-cooked meals.", "ಮನೆಯ ತಾಜಾ ಊಟದ ಬದಲು ಕೇವಲ ಜಂಕ್ ಫುಡ್ ತಿನ್ನುವುದು."),
                "quiz_seeds": [
                    ("Which food gives us vitamins and protects us from illness?", "ನಮಗೆ ವಿಟಮಿನ್ ನೀಡಿ ರೋಗಗಳಿಂದ ರಕ್ಷಿಸುವ ಆಹಾರ ಯಾವುದು?", ["Fresh fruits and vegetables", "Only candy", "Cold drinks", "Fried chips"], 0, "Fruits and greens are protective foods.", "ಹಣ್ಣು ಮತ್ತು ತರಕಾರಿಗಳು ರಕ್ಷಣೆ ನೀಡುವ ಆಹಾರ."),
                    ("Which is a Karnataka staple millet rich in calcium?", "ಕ್ಯಾಲ್ಸಿಯಂ ಸಮೃದ್ಧವಾಗಿರುವ ಕರ್ನಾಟಕದ ಪ್ರಮುಖ ಧಾನ್ಯ ಯಾವುದು?", ["Ragi", "Sugar", "Salt", "Oil"], 0, "Ragi mudde is made from it.", "ಇದರಿಂದ ರಾಗಿ ಮುದ್ದೆ ಮಾಡುತ್ತಾರೆ."),
                    ("Why should we wash vegetables before cutting?", "ತರಕಾರಿಗಳನ್ನು ಕತ್ತರಿಸುವ ಮೊದಲು ಏಕೆ ತೊಳೆಯಬೇಕು?", ["To remove dirt and germs", "To make them heavy", "To change colour", "To waste water"], 0, "Washing removes dust and pesticides.", "ತೊಳೆಯುವುದರಿಂದ ಧೂಳು ಮತ್ತು ಕೀಟಾಣುಗಳು ಹೋಗುತ್ತವೆ."),
                    ("Which food helps build muscles and grow?", "ಸ್ನಾಯುಗಳು ಮತ್ತು ಬೆಳವಣಿಗೆಗೆ ಸಹಾಯ ಮಾಡುವ ಆಹಾರ ಯಾವುದು?", ["Pulses and milk", "Only sugar", "Salt", "Water only"], 0, "Proteins help body growth.", "ಬೇಳೆಕಾಳು ಮತ್ತು ಹಾಲು ದೇಹದ ಬೆಳವಣಿಗೆಗೆ ಸಹಕಾರಿ."),
                    ("We should always keep cooked food:", "ಬೇಯಿಸಿದ ಆಹಾರವನ್ನು ನಾವು ಯಾವಾಗಲೂ ಹೇಗೆ ಇಡಬೇಕು?", ["Covered with a clean lid", "Open near dust", "On the floor", "Uncovered overnight"], 0, "Covering keeps flies and dust away.", "ಮುಚ್ಚಿಡುವುದರಿಂದ ನೊಣ ಮತ್ತು ಧೂಳು ದೂರವಿರುತ್ತವೆ."),
                ]
            },
            {
                "id": "c03_evs_ch05",
                "title": "Houses, Sense Organs, Teeth & Safety",
                "title_kn": "ಮನೆ, ಜ್ಞಾನೇಂದ್ರಿಯಗಳು, ಹಲ್ಲು ಮತ್ತು ಸುರಕ್ಷತೆ (Home & Health)",
                "recap": "We have 5 sense organs (eyes, ears, nose, tongue, skin). Brush teeth twice daily and follow safety rules at home and on roads.",
                "recap_kn": "ನಮಗೆ 5 ಜ್ಞಾನೇಂದ್ರಿಯಗಳಿವೆ (ಕಣ್ಣು, ಕಿವಿ, ಮೂಗು, ನಾಲಿಗೆ, ಚರ್ಮ). ದಿನಕ್ಕೆ ಎರಡು ಬಾರಿ ಹಲ್ಲುಜ್ಜಿ ಮತ್ತು ಸುರಕ್ಷತಾ ನಿಯಮ ಪಾಲಿಸಿ.",
                "terms": [
                    ("Sense Organs", "ಜ್ಞಾನೇಂದ್ರಿಯಗಳು", "Eyes, Ears, Nose, Tongue, Skin.", "ಕಣ್ಣು, ಕಿವಿ, ಮೂಗು, ನಾಲಿಗೆ, ಚರ್ಮ."),
                    ("Safety", "ಸುರಕ್ಷತೆ", "Avoiding sharp tools, fire, and unsafe roads.", "ಚೂಪಾದ ವಸ್ತು, ಬೆಂಕಿ ಮತ್ತು ರಸ್ತೆ ಅಪಾಯಗಳಿಂದ ದೂರವಿರುವುದು.")
                ],
                "formula": "5 Senses: See (Eyes) | Hear (Ears) | Smell (Nose) | Taste (Tongue) | Touch (Skin)",
                "formula_kn": "5 ಇಂದ್ರಿಯಗಳು: ನೋಡು (ಕಣ್ಣು) | ಕೇಳು (ಕಿವಿ) | ವಾಸನೆ (ಮೂಗು) | ರುಚಿ (ನಾಲಿಗೆ) | ಸ್ಪರ್ಶ (ಚರ್ಮ)",
                "widget": "classify",
                "example": ("Cross the road only at the zebra crossing after looking right, left, and right.", "ಬಲ, ಎಡ, ಬಲ ನೋಡಿ ಜೀಬ್ರಾ ಕ್ರಾಸಿಂಗ್‌ನಲ್ಲಿ ಮಾತ್ರ ರಸ್ತೆ ದಾಟಬೇಕು."),
                "mistake": ("Touching electrical switches with wet hands.", "ಒದ್ದೆ ಕೈಗಳಿಂದ ವಿದ್ಯುತ್ ಸ್ವಿಚ್ ಮುಟ್ಟುವುದು."),
                "quiz_seeds": [
                    ("How many sense organs do human beings have?", "ಮನುಷ್ಯರಿಗೆ ಎಷ್ಟು ಜ್ಞಾನೇಂದ್ರಿಯಗಳಿವೆ?", ["5", "3", "4", "6"], 0, "Eyes, ears, nose, tongue, and skin.", "ಕಣ್ಣು, ಕಿವಿ, ಮೂಗು, ನಾಲಿಗೆ ಮತ್ತು ಚರ್ಮ."),
                    ("Which sense organ helps us taste sweet or sour food?", "ಸಿಹಿ ಅಥವಾ ಹುಳಿ ರುಚಿ ತಿಳಿಯಲು ಸಹಾಯ ಮಾಡುವ ಅಂಗ:", ["Tongue", "Nose", "Ear", "Skin"], 0, "Taste buds are on the tongue.", "ರುಚಿ ಮೊಗ್ಗುಗಳು ನಾಲಿಗೆಯ ಮೇಲಿರುತ್ತವೆ."),
                    ("How many times a day should we brush our teeth?", "ದಿನಕ್ಕೆ ಎಷ್ಟು ಬಾರಿ ಹಲ್ಲುಜ್ಜಬೇಕು?", ["Twice (morning & night)", "Once a week", "Never", "Once a month"], 0, "Morning and before sleeping.", "ಬೆಳಿಗ್ಗೆ ಮತ್ತು ರಾತ್ರಿ ಮಲಗುವ ಮುನ್ನ."),
                    ("What should you NEVER touch with wet hands?", "ಒದ್ದೆ ಕೈಗಳಿಂದ ಯಾವುದನ್ನು ಎಂದಿಗೂ ಮುಟ್ಟಬಾರದು?", ["Electric switches", "Soap", "Towel", "Water bottle"], 0, "Water conducts electricity and causes shock.", "ನೀರು ವಿದ್ಯುತ್ ಪ್ರವಹಿಸಿ ಶಾಕ್ ಹೊಡೆಯಬಹುದು."),
                    ("Where should we cross a busy road?", "ಜನನಿಬಿಡ ರಸ್ತೆಯನ್ನು ಎಲ್ಲಿ ದಾಟಬೇಕು?", ["At the zebra crossing", "While running blindly", "Behind a moving bus", "Anywhere"], 0, "Zebra crossings are safe pedestrian paths.", "ಜೀಬ್ರಾ ಕ್ರಾಸಿಂಗ್ ಪಾದಚಾರಿಗಳಿಗೆ ಸುರಕ್ಷಿತ."),
                ]
            },
            {
                "id": "c03_evs_ch06",
                "title": "Community, Transport, Maps & My District",
                "title_kn": "ಸಾರಿಗೆ, ನಕ್ಷೆ ಮತ್ತು ನನ್ನ ಜಿಲ್ಲೆ (Community & Maps)",
                "recap": "Public facilities (school, hospital, post office, library) help everyone. Maps use North, South, East, West directions and symbols.",
                "recap_kn": "ಸಾರ್ವಜನಿಕ ಸೌಲಭ್ಯಗಳು (ಶಾಲೆ, ಆಸ್ಪತ್ರೆ, ಅಂಚೆ ಕಚೇರಿ, ಗ್ರಂಥಾಲಯ) ಎಲ್ಲರಿಗೂ ನೆರವಾಗುತ್ತವೆ. ನಕ್ಷೆಯು ದಿಕ್ಕು ಮತ್ತು ಸಂಕೇತಗಳನ್ನು ಬಳಸುತ್ತದೆ.",
                "terms": [
                    ("Public Facility", "ಸಾರ್ವಜನಿಕ ಸೌಲಭ್ಯ", "Services shared by everyone in a town/village.", "ಊರಿನ ಎಲ್ಲರೂ ಬಳಸುವ ಸೇವೆಗಳು."),
                    ("Map", "ನಕ್ಷೆ", "A drawing of a place showing directions and landmarks.", "ದಿಕ್ಕು ಮತ್ತು ಸ್ಥಳಗಳನ್ನು ತೋರಿಸುವ ಚಿತ್ರ.")
                ],
                "formula": "4 Cardinal Directions: North (Up), South (Down), East (Right), West (Left)",
                "formula_kn": "4 ಮುಖ್ಯ ದಿಕ್ಕುಗಳು: ಉತ್ತರ (ಮೇಲೆ), ದಕ್ಷಿಣ (ಕೆಳಗೆ), ಪೂರ್ವ (ಬಲ), ಪಶ್ಚಿಮ (ಎಡ)",
                "widget": "compass",
                "example": ("If you face the rising Sun (East), West is behind you, North is to your left, and South is to your right.", "ಉದಯಿಸುವ ಸೂರ್ಯನ (ಪೂರ್ವ) ಕಡೆ ಮುಖ ಮಾಡಿದರೆ, ಹಿಂದೆ ಪಶ್ಚಿಮ, ಎಡಕ್ಕೆ ಉತ್ತರ ಮತ್ತು ಬಲಕ್ಕೆ ದಕ್ಷಿಣ ಇರುತ್ತದೆ."),
                "mistake": ("Writing or damaging walls in public libraries or buses.", "ಸಾರ್ವಜನಿಕ ಗ್ರಂಥಾಲಯ ಅಥವಾ ಬಸ್ಸುಗಳಲ್ಲಿ ಗೋಡೆ/ಪುಸ್ತಕ ಹಾಳುಮಾಡುವುದು."),
                "quiz_seeds": [
                    ("In which direction does the Sun rise?", "ಸೂರ್ಯ ಯಾವ ದಿಕ್ಕಿನಲ್ಲಿ ಉದಯಿಸುತ್ತಾನೆ?", ["East", "West", "North", "South"], 0, "Morning sun rises in the East.", "ಬೆಳಿಗ್ಗೆ ಸೂರ್ಯ ಪೂರ್ವದಲ್ಲಿ ಹುಟ್ಟುತ್ತಾನೆ."),
                    ("Where do we go to borrow books to read?", "ಪುಸ್ತಕಗಳನ್ನು ಓದಲು ಎಲ್ಲಿಗೆ ಹೋಗುತ್ತೇವೆ?", ["Library", "Bus stand", "Post office", "Market"], 0, "Libraries store books for everyone.", "ಗ್ರಂಥಾಲಯದಲ್ಲಿ ಎಲ್ಲರಿಗಾಗಿ ಪುಸ್ತಕಗಳಿರುತ್ತವೆ."),
                    ("Which vehicle is used for air transport?", "ವಾಯು ಸಾರಿಗೆಗೆ ಬಳಸುವ ವಾಹನ ಯಾವುದು?", ["Aeroplane", "Bus", "Train", "Ship"], 0, "It flies in the sky.", "ಇದು ಆಕಾಶದಲ್ಲಿ ಹಾರುತ್ತದೆ."),
                    ("Who delivers letters to our homes?", "ನಮ್ಮ ಮನೆಗೆ ಪತ್ರಗಳನ್ನು ತಂದುಕೊಡುವವರು ಯಾರು?", ["Postman", "Driver", "Doctor", "Carpenter"], 0, "Works at the post office.", "ಅಂಚೆ ಕಚೇರಿಯಲ್ಲಿ ಕೆಲಸ ಮಾಡುತ್ತಾರೆ."),
                    ("On a map, North is usually shown at the:", "ನಕ್ಷೆಯಲ್ಲಿ ಉತ್ತರ ದಿಕ್ಕನ್ನು ಸಾಮಾನ್ಯವಾಗಿ ಎಲ್ಲಿ ತೋರಿಸಲಾಗುತ್ತದೆ?", ["Top", "Bottom", "Left", "Right"], 0, "Top of the map points North.", "ನಕ್ಷೆಯ ಮೇಲ್ಭಾಗ ಉತ್ತರವನ್ನು ತೋರಿಸುತ್ತದೆ."),
                ]
            }
        ]
    },
    {
        "id": "c03_eng",
        "name": "English (SL)",
        "name_kn": "ಇಂಗ್ಲಿಷ್ (English SL)",
        "icon_name": "menu_book",
        "color_hex": "#0EA5E9",
        "order_index": 3,
        "chapters": [
            {
                "id": "c03_eng_ch01",
                "title": "Unit 1: Greenwood (Nature & Plants)",
                "title_kn": "ಘಟಕ 1: ಗ್ರೀನ್‌ವುಡ್ (ಪ್ರಕೃತಿ ಮತ್ತು ಸಸ್ಯಗಳು)",
                "recap": "Learn vocabulary about trees, gardens, birds, and naming words (nouns) from Unit 1.",
                "recap_kn": "ಮರಗಳು, ತೋಟ, ಪಕ್ಷಿಗಳು ಮತ್ತು ನಾಮಪದಗಳ (Nouns) ಇಂಗ್ಲಿಷ್ ಪದಗಳನ್ನು ಕಲಿಯಿರಿ.",
                "terms": [
                    ("Noun", "ನಾಮಪದ", "Name of a person, place, animal, or thing.", "ವ್ಯಕ್ತಿ, ಸ್ಥಳ, ಪ್ರಾಣಿ ಅಥವಾ ವಸ್ತುವಿನ ಹೆಸರು."),
                    ("Plural (-s)", "ಬಹುವಚನ", "Adding -s for more than one (tree -> trees).", "ಒಂದಕ್ಕಿಂತ ಹೆಚ್ಚು ತೋರಿಸಲು -s ಸೇರಿಸುವುದು.")
                ],
                "formula": "1 Tree (Singular) -> 2 Trees (Plural)",
                "formula_kn": "1 Tree (ಏಕವಚನ) -> 2 Trees (ಬಹುವಚನ)",
                "widget": "vocab_match",
                "example": ("'The green tree has sweet fruits.' -> 'tree' and 'fruits' are nouns.", "'The green tree has sweet fruits.' -> 'tree' ಮತ್ತು 'fruits' ನಾಮಪದಗಳು."),
                "mistake": ("Forgetting to add -s when talking about many objects.", "ಹಲವು ವಸ್ತುಗಳ ಬಗ್ಗೆ ಮಾತನಾಡುವಾಗ -s ಸೇರಿಸಲು ಮರೆಯುವುದು."),
                "quiz_seeds": [
                    ("Which word is a naming word (noun)?", "ಈ ಕೆಳಗಿನವುಗಳಲ್ಲಿ ನಾಮಪದ (Noun) ಯಾವುದು?", ["Garden", "Run", "Green", "Quickly"], 0, "A garden is a place.", "ತೋಟ (Garden) ಒಂದು ಸ್ಥಳವಾಗಿದೆ."),
                    ("What is the plural of 'flower'?", "'flower' ನ ಬಹುವಚನ ಯಾವುದು?", ["flowers", "floweres", "flowered", "flowering"], 0, "Add -s to flower.", "flower ಗೆ -s ಸೇರಿಸಿ."),
                    ("Opposite of 'tall' is:", "'tall' ನ ವಿರುದ್ಧ ಪದ:", ["short", "big", "high", "green"], 0, "Not tall = short.", "ಎತ್ತರ x ಕುಳ್ಳ."),
                    ("Choose the correct spelling:", "ಸರಿಯಾದ ಇಂಗ್ಲಿಷ್ ಕಾಗುಣಿತ ಆರಿಸಿ:", ["Leaves", "Leeves", "Leavs", "Leafs"], 0, "More than one leaf is leaves.", "ಒಂದಕ್ಕಿಂತ ಹೆಚ್ಚು ಎಲೆಗಳು = Leaves."),
                    ("Birds build their ___ on trees.", "ಪಕ್ಷಿಗಳು ಮರಗಳ ಮೇಲೆ ತಮ್ಮ ___ ಕಟ್ಟುತ್ತವೆ.", ["nests", "caves", "dens", "roads"], 0, "Home of a bird.", "ಪಕ್ಷಿಗಳ ಮನೆ."),
                ]
            },
            {
                "id": "c03_eng_ch02",
                "title": "Unit 2: Head, Shoulders, Knees and Toes",
                "title_kn": "ಘಟಕ 2: ದೇಹದ ಭಾಗಗಳು ಮತ್ತು ಕ್ರಿಯಾಪದಗಳು",
                "recap": "Identify body parts in English and match simple action words (verbs) like clap, jump, walk, and see.",
                "recap_kn": "ದೇಹದ ಭಾಗಗಳ ಇಂಗ್ಲಿಷ್ ಹೆಸರುಗಳು ಮತ್ತು ಸರಳ ಕ್ರಿಯಾಪದಗಳನ್ನು (clap, jump, walk) ಕಲಿಯಿರಿ.",
                "terms": [
                    ("Verb (Action Word)", "ಕ್ರಿಯಾಪದ", "Word showing an action: jump, clap, nod.", "ಕ್ರಿಯೆಯನ್ನು ತೋರಿಸುವ ಪದ: jump, clap, nod."),
                    ("Body Parts", "ದೇಹದ ಭಾಗಗಳು", "Head, shoulders, knees, toes, eyes, ears.", "ತಲೆ, ಭುಜ, ಮೊಣಕಾಲು, ಕಾಲ್ಬೆರಳು, ಕಣ್ಣು, ಕಿವಿ.")
                ],
                "formula": "I see with my eyes | I hear with my ears | I walk with my legs",
                "formula_kn": "ನಾನು ಕಣ್ಣುಗಳಿಂದ ನೋಡುತ್ತೇನೆ | ಕಿವಿಗಳಿಂದ ಕೇಳುತ್ತೇನೆ | ಕಾಲುಗಳಿಂದ ನಡೆಯುತ್ತೇನೆ",
                "widget": "vocab_match",
                "example": ("'Clap your hands!' -> 'Clap' is the action word.", "'Clap your hands!' -> 'Clap' ಕ್ರಿಯಾಪದವಾಗಿದೆ."),
                "mistake": ("Confusing 'knees' (silent k) spelling as 'nees'.", "'knees' ಪದದಲ್ಲಿ ಮೊದಲ 'k' ಅನ್ನು ಮರೆಯುವುದು."),
                "quiz_seeds": [
                    ("Which word is an action word (verb)?", "ಈ ಕೆಳಗಿನವುಗಳಲ್ಲಿ ಕ್ರಿಯಾಪದ (Verb) ಯಾವುದು?", ["Jump", "Nose", "Hand", "Knee"], 0, "Jumping is an action you do.", "ಜಿಗಿಯುವುದು ಒಂದು ಕ್ರಿಯೆ."),
                    ("We use our ___ to smell flowers.", "ಹೂವುಗಳ ವಾಸನೆ ನೋಡಲು ನಾವು ___ ಬಳಸುತ್ತೇವೆ.", ["nose", "ears", "toes", "knees"], 0, "Organ for smelling.", "ವಾಸನೆ ಗ್ರಹಿಸುವ ಅಂಗ."),
                    ("Choose the correct spelling:", "ಸರಿಯಾದ ಕಾಗುಣಿತ ಆರಿಸಿ:", ["Shoulders", "Sholders", "Showlders", "Shulders"], 0, "Starts with S-h-o-u-l.", "S-h-o-u-l ನಿಂದ ಪ್ರಾರಂಭವಾಗುತ್ತದೆ."),
                    ("How many fingers do we have on two hands?", "ನಮ್ಮ ಎರಡು ಕೈಗಳಲ್ಲಿ ಒಟ್ಟು ಎಷ್ಟು ಬೆರಳುಗಳಿವೆ?", ["Ten", "Five", "Eight", "Two"], 0, "5 + 5 = 10.", "5 + 5 = 10."),
                    ("Which pair rhymes with 'toes'?", "'toes' ಜೊತೆ ಪ್ರಾಸಬದ್ಧವಾಗುವ ಪದ ಯಾವುದು?", ["nose", "hand", "leg", "head"], 0, "toes - nose.", "toes - nose."),
                ]
            },
            {
                "id": "c03_eng_ch03",
                "title": "Unit 3: Celebrations",
                "title_kn": "ಘಟಕ 3: ಹಬ್ಬಗಳು ಮತ್ತು ಸಂಭ್ರಮ (Celebrations)",
                "recap": "Read about festivals, greetings, polite words (please, thank you, sorry), and simple describing words.",
                "recap_kn": "ಹಬ್ಬಗಳು, ಶುಭಾಶಯಗಳು, ವಿನಯದ ಪದಗಳು (Please, Thank you) ಮತ್ತು ವಿಶೇಷಣಗಳನ್ನು ಕಲಿಯಿರಿ.",
                "terms": [
                    ("Polite Words", "ವಿನಯದ ಪದಗಳು", "Please, Thank you, Excuse me, Sorry.", "ದಯವಿಟ್ಟು, ಧನ್ಯವಾದಗಳು, ಕ್ಷಮಿಸಿ."),
                    ("Adjective", "ವಿಶೇಷಣ", "Describing word: bright, happy, sweet.", "ವಿವರಿಸುವ ಪದ: bright, happy, sweet.")
                ],
                "formula": "Polite Greeting: 'Happy Festival!' / 'Thank you very much!'",
                "formula_kn": "ಶುಭಾಶಯ: 'Happy Festival!' / 'Thank you very much!'",
                "widget": "vocab_match",
                "example": ("'Bright lamps' -> 'Bright' describes the noun 'lamps'.", "'Bright lamps' -> 'Bright' ಎಂಬುದು 'lamps' ಅನ್ನು ವಿವರಿಸುತ್ತದೆ."),
                "mistake": ("Forgetting capital letters for festival names like Diwali or Eid.", "ಹಬ್ಬಗಳ ಹೆಸರಿನ ಮೊದಲ ಅಕ್ಷರವನ್ನು Capital ಬರೆಯಲು ಮರೆಯುವುದು."),
                "quiz_seeds": [
                    ("What do you say when someone gives you a gift?", "ಯಾರಾದರೂ ಉಡುಗೊರೆ ನೀಡಿದಾಗ ನೀವು ಏನು ಹೇಳುತ್ತೀರಿ?", ["Thank you", "Goodbye", "Sorry", "Come here"], 0, "Show gratitude.", "ಕೃತಜ್ಞತೆ ತೋರಿಸಿ."),
                    ("Which word describes a festival lamp?", "ದೀಪವನ್ನು ವಿವರಿಸುವ ಪದ (Adjective) ಯಾವುದು?", ["Bright", "Run", "Jump", "Chair"], 0, "Adjectives describe things.", "ವಿಶೇಷಣವು ವಸ್ತುವನ್ನು ವಿವರಿಸುತ್ತದೆ."),
                    ("What do you say when you want to ask politely?", "ವಿನಯದಿಂದ ಏನನ್ನಾದರೂ ಕೇಳುವಾಗ ಏನು ಹೇಳುತ್ತೀರಿ?", ["Please", "No", "Go", "Stop"], 0, "Magic polite word.", "ವಿನಯದ ಪದ."),
                    ("Opposite of 'happy' is:", "'happy' ನ ವಿರುದ್ಧ ಪದ:", ["sad", "glad", "joy", "bright"], 0, "Not happy = sad.", "ಸಂತೋಷ x ದುಃಖ."),
                    ("Which sentence starts with a capital letter correctly?", "ಸರಿಯಾದ Capital ಅಕ್ಷರದಿಂದ ಪ್ರಾರಂಭವಾಗುವ ವಾಕ್ಯ ಯಾವುದು?", ["We celebrate festivals together.", "we celebrate festivals together.", "WE CELEBRATE.", "we Celebrate."], 0, "First letter of a sentence is capital.", "ವಾಕ್ಯದ ಮೊದಲ ಅಕ್ಷರ Capital ಆಗಿರಬೇಕು."),
                ]
            },
            {
                "id": "c03_eng_ch04",
                "title": "Unit 4: Things we Use",
                "title_kn": "ಘಟಕ 4: ನಾವು ಬಳಸುವ ವಸ್ತುಗಳು (Things we Use)",
                "recap": "Identify everyday classroom and home objects, and practice 'a' vs 'an' and 'this' vs 'that'.",
                "recap_kn": "ದಿನನಿತ್ಯದ ವಸ್ತುಗಳ ಹೆಸರುಗಳು ಮತ್ತು 'a'/'an' ಹಾಗೂ 'this'/'that' ಬಳಕೆಯನ್ನು ಅಭ್ಯಾಸ ಮಾಡಿ.",
                "terms": [
                    ("Article 'an'", "ಉಪಪದ 'an'", "Used before vowel sounds (a, e, i, o, u): an apple, an umbrella.", "ಸ್ವರ ಶಬ್ದಗಳ ಮುಂದೆ ಬಳಸುತ್ತಾರೆ: an apple, an umbrella."),
                    ("Article 'a'", "ಉಪಪದ 'a'", "Used before consonant sounds: a book, a pen.", "ವ್ಯಂಜನ ಶಬ್ದಗಳ ಮುಂದೆ ಬಳಸುತ್ತಾರೆ: a book, a pen.")
                ],
                "formula": "a + consonant sound (a pencil) | an + vowel sound (an eraser)",
                "formula_kn": "a + ವ್ಯಂಜನ ಶಬ್ದ (a pencil) | an + ಸ್ವರ ಶಬ್ದ (an eraser)",
                "widget": "vocab_match",
                "example": ("We use 'an umbrella' because umbrella starts with vowel sound 'u'.", "umbrella ಸ್ವರದಿಂದ ಪ್ರಾರಂಭವಾಗುವುದರಿಂದ 'an umbrella' ಬಳಸುತ್ತೇವೆ."),
                "mistake": ("Using 'a' before 'apple' or 'umbrella'.", "'apple' ಅಥವಾ 'umbrella' ಮುಂದೆ 'a' ಬಳಸುವುದು."),
                "quiz_seeds": [
                    ("Choose the correct article: ___ umbrella", "ಸರಿಯಾದ ಪದ ಆರಿಸಿ: ___ umbrella", ["an", "a", "two", "are"], 0, "Umbrella starts with a vowel sound.", "Umbrella ಸ್ವರ ಶಬ್ದದಿಂದ ಪ್ರಾರಂಭವಾಗುತ್ತದೆ."),
                    ("Choose the correct article: ___ pencil", "ಸರಿಯಾದ ಪದ ಆರಿಸಿ: ___ pencil", ["a", "an", "are", "were"], 0, "Pencil starts with consonant 'p'.", "Pencil ವ್ಯಂಜನ 'p' ನಿಂದ ಪ್ರಾರಂಭವಾಗುತ್ತದೆ."),
                    ("Which object do we use to write in a notebook?", "ನೋಟ್‌ಬುಕ್‌ನಲ್ಲಿ ಬರೆಯಲು ನಾವು ಏನು ಬಳಸುತ್ತೇವೆ?", ["Pen", "Plate", "Spoon", "Broom"], 0, "Writing tool.", "ಬರೆಯುವ ಸಾಧನ."),
                    ("Use 'This' for something that is:", "'This' ಅನ್ನು ಯಾವಾಗ ಬಳಸುತ್ತಾರೆ?", ["Near to us", "Very far away", "In the sky", "Yesterday"], 0, "This = near, That = far.", "This = ಹತ್ತಿರ, That = ದೂರ."),
                    ("What is the plural of 'box'?", "'box' ನ ಬಹುವಚನ ಯಾವುದು?", ["boxes", "boxs", "box", "boxies"], 0, "Words ending in x take -es.", "x ನಿಂದ ಕೊನೆಗೊಳ್ಳುವ ಪದಗಳಿಗೆ -es ಸೇರುತ್ತದೆ."),
                ]
            },
            {
                "id": "c03_eng_ch05",
                "title": "Unit 5: Let's Count",
                "title_kn": "ಘಟಕ 5: ಎಣಿಸೋಣ ಬನ್ನಿ (Let's Count)",
                "recap": "Read and spell English number words (one to twenty) and practice 'How many?' questions.",
                "recap_kn": "ಇಂಗ್ಲಿಷ್ ಸಂಖ್ಯಾ ಪದಗಳನ್ನು (one ನಿಂದ twenty) ಓದುವುದು, ಬರೆಯುವುದು ಮತ್ತು 'How many?' ಪ್ರಶ್ನೆಗಳನ್ನು ಅಭ್ಯಾಸ ಮಾಡಿ.",
                "terms": [
                    ("Number Words", "ಸಂಖ್ಯಾ ಪದಗಳು", "One, two, three ... ten, eleven ... twenty.", "ಒಂದರಿಂದ ಇಪ್ಪತ್ತರವರೆಗಿನ ಇಂಗ್ಲಿಷ್ ಪದಗಳು."),
                    ("How many?", "ಎಷ್ಟು?", "Question phrase used to ask for a count.", "ಎಣಿಕೆ ಕೇಳಲು ಬಳಸುವ ಪ್ರಶ್ನೆ.")
                ],
                "formula": "There is 1 book. / There are 5 books.",
                "formula_kn": "There is 1 book. (ಏಕವಚನ) / There are 5 books. (ಬಹುವಚನ)",
                "widget": "vocab_match",
                "example": ("'There are twelve birds on the branch.' -> Twelve = 12.", "'There are twelve birds on the branch.' -> Twelve = 12."),
                "mistake": ("Spelling 'eight' as 'eigh' or 'fourteen' without 'u'.", "'eight' ಮತ್ತು 'fourteen' ಕಾಗುಣಿತದಲ್ಲಿ ತಪ್ಪು ಮಾಡುವುದು."),
                "quiz_seeds": [
                    ("Which word spells the number 12?", "12 ಸಂಖ್ಯೆಯ ಸರಿಯಾದ ಇಂಗ್ಲಿಷ್ ಪದ ಯಾವುದು?", ["Twelve", "Twleve", "Twenty", "Two"], 0, "Starts with T-w-e-l.", "T-w-e-l ನಿಂದ ಪ್ರಾರಂಭವಾಗುತ್ತದೆ."),
                    ("Fill in: There ___ five apples on the table.", "ಖಾಲಿ ಜಾಗ ತುಂಬಿ: There ___ five apples on the table.", ["are", "is", "am", "an"], 0, "Use 'are' for plural nouns.", "ಬಹುವಚನಕ್ಕೆ 'are' ಬಳಸಿ."),
                    ("What number word comes after 'fifteen'?", "'fifteen' ನಂತರ ಬರುವ ಸಂಖ್ಯಾ ಪದ:", ["sixteen", "fourteen", "seventeen", "fifty"], 0, "15 + 1 = 16.", "15 + 1 = 16."),
                    ("How is 8 spelled in English?", "8 ಅನ್ನು ಇಂಗ್ಲಿಷ್‌ನಲ್ಲಿ ಹೇಗೆ ಬರೆಯುತ್ತಾರೆ?", ["Eight", "Eigt", "Aight", "Eat"], 0, "E-i-g-h-t.", "E-i-g-h-t."),
                    ("Choose the correct sentence:", "ಸರಿಯಾದ ವಾಕ್ಯ ಆರಿಸಿ:", ["There is one sun.", "There are one sun.", "There is five suns.", "There am one sun."], 0, "Use 'is' for one thing.", "ಒಂದು ವಸ್ತುವಿಗೆ 'is' ಬಳಸಿ."),
                ]
            }
        ]
    },
    {
        "id": "c03_kan",
        "name": "Kannada (FL)",
        "name_kn": "ಕನ್ನಡ (ಪ್ರಥಮ ಭಾಷೆ)",
        "icon_name": "translate",
        "color_hex": "#D97706",
        "order_index": 4,
        "chapters": [
            {
                "id": "c03_kan_ch01",
                "title": "ತುತ್ತೂರಿ ಮತ್ತು ನನ್ನ ಕನಸು (Tutturi & Nanna Kanasu)",
                "title_kn": "ತುತ್ತೂರಿ (ಪದ್ಯ) ಮತ್ತು ನನ್ನ ಕನಸು",
                "recap": "ಜಿ.ಪಿ. ರಾಜರತ್ನಂ ಅವರ 'ತುತ್ತೂರಿ' ಪದ್ಯದ ಆಶಯ, ಸರಳ ಪದಗಳು ಹಾಗೂ 'ನನ್ನ ಕನಸು' ಪಾಠದ ನೀತಿ: ಹಿರಿಯರ ಮಾತು ಕೇಳುವುದು ಮತ್ತು ಉತ್ತಮ ಕನಸು ಕಾಣುವುದು.",
                "recap_kn": "ಜಿ.ಪಿ. ರಾಜರತ್ನಂ ಅವರ 'ತುತ್ತೂರಿ' ಪದ್ಯದ ಆಶಯ, ಸರಳ ಪದಗಳು ಹಾಗೂ 'ನನ್ನ ಕನಸು' ಪಾಠದ ನೀತಿ: ಹಿರಿಯರ ಮಾತು ಕೇಳುವುದು ಮತ್ತು ಉತ್ತಮ ಕನಸು ಕಾಣುವುದು.",
                "terms": [
                    ("ತುತ್ತೂರಿ (Tutturi)", "ತುತ್ತೂರಿ", "ಊದುವ ಒಂದು ಆಟಿಕೆ ವಾದ್ಯ.", "A toy horn blown by children."),
                    ("ಪ್ರಾಸಪದ (Rhyme)", "ಪ್ರಾಸಪದ", "ಕೊನೆಯ ಅಕ್ಷರ ಒಂದೇ ರೀತಿ ಇರುವ ಪದಗಳು (ಬಣ್ಣ - ಕಣ್ಣ).", "Words ending with similar sounds.")
                ],
                "formula": "ಕವಿ: ಜಿ.ಪಿ. ರಾಜರತ್ನಂ | ಪದ್ಯ: ತುತ್ತೂರಿ",
                "formula_kn": "ಕವಿ: ಜಿ.ಪಿ. ರಾಜರತ್ನಂ | ಪದ್ಯ: ತುತ್ತೂರಿ",
                "widget": "vocab_match",
                "example": ("'ಬಣ್ಣದ ತಗಡಿನ ತುತ್ತೂರಿ' ಪದ್ಯದಲ್ಲಿ ಮಗುವಿನ ಸಂತೋಷವನ್ನು ವರ್ಣಿಸಲಾಗಿದೆ.", "'Bannada tagadina tutturi' poem describes a child's joy with a colourful toy horn."),
                "mistake": ("ಕಾಗುಣಿತದಲ್ಲಿ ಒತ್ತಕ್ಷರಗಳನ್ನು (ತುತ್ತೂರಿ, ಕನಸು) ಬಿಡುವುದು.", "Missing conjunct consonants (ottakshara) in Kannada spelling."),
                "quiz_seeds": [
                    ("'ತುತ್ತೂರಿ' ಪದ್ಯವನ್ನು ಬರೆದ ಕವಿ ಯಾರು?", "Who wrote the poem 'Tutturi'?", ["ಜಿ.ಪಿ. ರಾಜರತ್ನಂ", "ಕುವೆಂಪು", "ಬೇಂದ್ರೆ", "ಶಿವರುದ್ರಪ್ಪ"], 0, "G.P. Rajarathnam.", "ಜಿ.ಪಿ. ರಾಜರತ್ನಂ."),
                    ("ತುತ್ತೂರಿ ಯಾವುದರಿಂದ ಮಾಡಲ್ಪಟ್ಟಿತ್ತು?", "What was the tutturi made of?", ["ಬಣ್ಣದ ತಗಡು", "ಕಲ್ಲು", "ಮಣ್ಣು", "ಗಾಜು"], 0, "Bannada tagadu.", "ಬಣ್ಣದ ತಗಡು."),
                    ("'ಕನಸು' ಪದದ ವಿರುದ್ಧ ಪದ ಯಾವುದು?", "Opposite of 'Kanasu' (dream)?", ["ನನಸು", "ನಿದ್ರೆ", "ರಾತ್ರಿ", "ಬೆಳಗು"], 0, "ಕನಸು x ನನಸು.", "Kanasu x Nanasu."),
                    ("'ಮರ' ಪದದ ಬಹುವಚನ ಯಾವುದು?", "Plural of 'Mara' (tree)?", ["ಮರಗಳು", "ಮರವು", "ಮರದ", "ಮರಕ್ಕೆ"], 0, "ಬಹುವಚನಕ್ಕೆ '-ಗಳು' ಸೇರುತ್ತದೆ.", "Add '-galu' for plural."),
                    ("ಪ್ರಾಸಪದ ಗುರುತಿಸಿ: ತುತ್ತೂರಿ - ___", "Identify the rhyming word for Tutturi:", ["ಕಸ್ತೂರಿ", "ಮನೆ", "ಬಾಗಿಲು", "ಹೂವು"], 0, "ಕೊನೆಯ ಧ್ವನಿ ಒಂದೇ ಇರಬೇಕು.", "Same ending sound."),
                ]
            },
            {
                "id": "c03_kan_ch02",
                "title": "ಸ್ವಾತಂತ್ರ್ಯ ದಿನಾಚರಣೆ ಮತ್ತು ಈಸೂರ ಸ್ವಗತ",
                "title_kn": "ಸ್ವಾತಂತ್ರ್ಯ ದಿನಾಚರಣೆ, ಕಂದ ಮತ್ತು ಈಸೂರ ಸ್ವಗತ",
                "recap": "ಆಗಸ್ಟ್ 15 ರ ಸ್ವಾತಂತ್ರ್ಯ ದಿನಾಚರಣೆ, ರಾಷ್ಟ್ರಧ್ವಜದ ಬಣ್ಣಗಳು, ಹಾಗೂ ದೇಶಭಕ್ತಿ ಸಾರುವ ಈಸೂರು ಗ್ರಾಮದ ವೀರ ಕಥೆಯ ಸಾರಾಂಶ.",
                "recap_kn": "ಆಗಸ್ಟ್ 15 ರ ಸ್ವಾತಂತ್ರ್ಯ ದಿನಾಚರಣೆ, ರಾಷ್ಟ್ರಧ್ವಜದ ಬಣ್ಣಗಳು, ಹಾಗೂ ದೇಶಭಕ್ತಿ ಸಾರುವ ಈಸೂರು ಗ್ರಾಮದ ವೀರ ಕಥೆಯ ಸಾರಾಂಶ.",
                "terms": [
                    ("ರಾಷ್ಟ್ರಧ್ವಜ", "National Flag", "ಕೇಸರಿ, ಬಿಳಿ, ಹಸಿರು ಬಣ್ಣಗಳ ತ್ರಿವರ್ಣ ಧ್ವಜ.", "Tricolour flag: Saffron, White, Green."),
                    ("ಸ್ವಾತಂತ್ರ್ಯ", "Independence", "ಭಾರತಕ್ಕೆ 1947 ಆಗಸ್ಟ್ 15 ರಂದು ದೊರೆಯಿತು.", "India became independent on 15 Aug 1947.")
                ],
                "formula": "ಕೇಸರಿ (ತ್ಯಾಗ) + ಬಿಳಿ (ಶಾಂತಿ) + ಹಸಿರು (ಸಮೃದ್ಧಿ)",
                "formula_kn": "ಕೇಸರಿ (ತ್ಯಾಗ) + ಬಿಳಿ (ಶಾಂತಿ) + ಹಸಿರು (ಸಮೃದ್ಧಿ)",
                "widget": "vocab_match",
                "example": ("ರಾಷ್ಟ್ರಧ್ವಜದ ಮಧ್ಯದಲ್ಲಿರುವ ನೀಲಿ ಅಶೋಕ ಚಕ್ರದಲ್ಲಿ 24 ಗೆರೆಗಳಿವೆ.", "The Ashoka Chakra in the centre of our flag has 24 spokes."),
                "mistake": ("ಧ್ವಜದ ಬಣ್ಣಗಳ ಕ್ರಮವನ್ನು ತಲೆಕೆಳಗಾಗಿ ಹೇಳುವುದು.", "Mixing up the order of colours in the national flag."),
                "quiz_seeds": [
                    ("ನಾವು ಸ್ವಾತಂತ್ರ್ಯ ದಿನಾಚರಣೆಯನ್ನು ಯಾವಾಗ ಆಚರಿಸುತ್ತೇವೆ?", "When do we celebrate Independence Day?", ["ಆಗಸ್ಟ್ 15", "ಜನವರಿ 26", "ಅಕ್ಟೋಬರ್ 2", "ನವೆಂಬರ್ 1"], 0, "August 15.", "ಆಗಸ್ಟ್ 15."),
                    ("ರಾಷ್ಟ್ರಧ್ವಜದ ಮೇಲ್ಭಾಗದಲ್ಲಿ ಯಾವ ಬಣ್ಣ ಇರುತ್ತದೆ?", "Which colour is at the top of the Indian flag?", ["ಕೇಸರಿ", "ಹಸಿರು", "ನೀಲಿ", "ಕಪ್ಪು"], 0, "Saffron is on top.", "ಕೇಸರಿ ಬಣ್ಣ ಮೇಲಿದೆ."),
                    ("ಬಿಳಿ ಬಣ್ಣದ ಮಧ್ಯದಲ್ಲಿರುವ ಚಕ್ರದ ಹೆಸರೇನು?", "Name of the wheel in the white band?", ["ಅಶೋಕ ಚಕ್ರ", "ಸೂರ್ಯ ಚಕ್ರ", "ಚಂದ್ರ ಚಕ್ರ", "ರಥ ಚಕ್ರ"], 0, "Ashoka Chakra.", "ಅಶೋಕ ಚಕ್ರ."),
                    ("ಈಸೂರು ಗ್ರಾಮವು ಯಾವ ಹೋರಾಟಕ್ಕೆ ಪ್ರಸಿದ್ಧವಾಗಿದೆ?", "Esuru village is famous for:", ["ಸ್ವಾತಂತ್ರ್ಯ ಹೋರಾಟ", "ಕ್ರಿಕೆಟ್ ಆಟ", "ಮೀನುಗಾರಿಕೆ", "ಗಣಿಗಾರಿಕೆ"], 0, "Freedom struggle.", "ಸ್ವಾತಂತ್ರ್ಯ ಹೋರಾಟ."),
                    ("'ದೇಶ' ಪದಕ್ಕೆ ಸಮಾನಾರ್ಥಕ ಪದ ಯಾವುದು?", "Synonym for 'Desha' (country)?", ["ನಾಡು / ರಾಷ್ಟ್ರ", "ಮನೆ", "ಕಾಡು", "ನದಿ"], 0, "ನಾಡು ಅಥವಾ ರಾಷ್ಟ್ರ.", "Naadu or Rashtra."),
                ]
            },
            {
                "id": "c03_kan_ch03",
                "title": "ಚಿಗುರು, ಪ್ರಾಮಾಣಿಕ ಬಾಲಕ ಮತ್ತು ಸಂಕ್ರಾಂತಿ",
                "title_kn": "ಚಿಗುರು, ಪ್ರಾಮಾಣಿಕ ಬಾಲಕ ಮತ್ತು ಸಂಕ್ರಾಂತಿ",
                "recap": "ಪ್ರಾಮಾಣಿಕತೆಯ ಮೌಲ್ಯ ('ಪ್ರಾಮಾಣಿಕ ಬಾಲಕ'), ಪ್ರಕೃತಿಯ ಸೊಬಗು ('ಚಿಗುರು') ಮತ್ತು ಸುಗ್ಗಿ ಹಬ್ಬ 'ಸಂಕ್ರಾಂತಿ' (ಎಳ್ಳು-ಬೆಲ್ಲ) ಮಹತ್ವ.",
                "recap_kn": "ಪ್ರಾಮಾಣಿಕತೆಯ ಮೌಲ್ಯ ('ಪ್ರಾಮಾಣಿಕ ಬಾಲಕ'), ಪ್ರಕೃತಿಯ ಸೊಬಗು ('ಚಿಗುರು') ಮತ್ತು ಸುಗ್ಗಿ ಹಬ್ಬ 'ಸಂಕ್ರಾಂತಿ' (ಎಳ್ಳು-ಬೆಲ್ಲ) ಮಹತ್ವ.",
                "terms": [
                    ("ಪ್ರಾಮಾಣಿಕತೆ", "Honesty", "ಸತ್ಯ ಹೇಳುವುದು ಮತ್ತು ಇತರರ ವಸ್ತುವನ್ನು ಹಿಂದಿರುಗಿಸುವುದು.", "Speaking the truth and returning lost items."),
                    ("ಸಂಕ್ರಾಂತಿ", "Sankranti", "ರೈತರ ಸುಗ್ಗಿ ಹಬ್ಬ; ಎಳ್ಳು-ಬೆಲ್ಲ ಹಂಚುವ ಸಂಪ್ರದಾಯ.", "Harvest festival; sharing ellu-bella.")
                ],
                "formula": "ಎಳ್ಳು ಬೆಲ್ಲ ತಿಂದು ಒಳ್ಳೆಯ ಮಾತನಾಡು!",
                "formula_kn": "ಎಳ್ಳು ಬೆಲ್ಲ ತಿಂದು ಒಳ್ಳೆಯ ಮಾತನಾಡು!",
                "widget": "vocab_match",
                "example": ("ಸಂಕ್ರಾಂತಿ ಹಬ್ಬದಲ್ಲಿ ಎಳ್ಳು, ಬೆಲ್ಲ, ಕೊಬ್ಬರಿ ಮತ್ತು ಕಬ್ಬು ಹಂಚುತ್ತಾರೆ.", "During Sankranti, people share sesame, jaggery, coconut, and sugarcane."),
                "mistake": ("ಸಂಕ್ರಾಂತಿ ಮತ್ತು ದೀಪಾವಳಿ ಹಬ್ಬಗಳ ಆಚರಣೆಯನ್ನು ಗೊಂದಲ ಮಾಡಿಕೊಳ್ಳುವುದು.", "Confusing Sankranti traditions with Deepavali."),
                "quiz_seeds": [
                    ("ಪ್ರಾಮಾಣಿಕ ಬಾಲಕ ಕಥೆಯ ಮುಖ್ಯ ನೀತಿ ಏನು?", "Main moral of 'Pramanika Balaka'?", ["ಸತ್ಯ ಮತ್ತು ಪ್ರಾಮಾಣಿಕತೆ", "ಕೋಪ", "ಸೋಮಾರಿತನ", "ಸುಳ್ಳು ಹೇಳುವುದು"], 0, "Honesty is the best policy.", "ಸತ್ಯ ಮತ್ತು ಪ್ರಾಮಾಣಿಕತೆ."),
                    ("ಸಂಕ್ರಾಂತಿ ಹಬ್ಬದಲ್ಲಿ ಏನನ್ನು ಹಂಚುತ್ತಾರೆ?", "What is shared during Sankranti?", ["ಎಳ್ಳು ಮತ್ತು ಬೆಲ್ಲ", "ಕಲ್ಲು ಮತ್ತು ಮಣ್ಣು", "ಬಣ್ಣದ ನೀರು", "ಪಟಾಕಿ ಮಾತ್ರ"], 0, "Ellu and Bella.", "ಎಳ್ಳು ಮತ್ತು ಬೆಲ್ಲ."),
                    ("'ಚಿಗುರು' ಎಂದರೆ ಏನು?", "What does 'Chiguru' mean?", ["ಹೊಸ ಎಲೆ / ಮೊಳಕೆ", "ಒಣಗಿದ ಮರ", "ಬೇರು", "ಹಣ್ಣು"], 0, "New tender leaves.", "ಹೊಸ ಎಲೆ / ಮೊಳಕೆ."),
                    ("'ಸತ್ಯ' ಪದದ ವಿರುದ್ಧ ಪದ ಯಾವುದು?", "Opposite of 'Satya' (truth)?", ["ಅಸತ್ಯ / ಸುಳ್ಳು", "ನಿಜ", "ಒಳ್ಳೆಯದು", "ಧರ್ಮ"], 0, "ಸತ್ಯ x ಅಸತ್ಯ.", "Satya x Asatya."),
                    ("ರೈತರು ಬೆಳೆ ಕೊಯ್ಲು ಮಾಡುವ ಹಬ್ಬ ಯಾವುದು?", "Which is the harvest festival of farmers?", ["ಸಂಕ್ರಾಂತಿ", "ಹೋಳಿ", "ರಕ್ಷಾಬಂಧನ", "ಕ್ರಿಸ್ಮಸ್"], 0, "Makara Sankranti.", "ಮಕರ ಸಂಕ್ರಾಂತಿ."),
                ]
            }
        ]
    }
]
