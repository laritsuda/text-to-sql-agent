import json
from sql_generator import question_to_sql

with open("evals/questions.json") as f:   # opens and reads the questions file
    questions = json.load(f)

for q in questions:
    print(f"===== {q['id']}: {q['question']}")
    print(question_to_sql(q["question"]))
    print()