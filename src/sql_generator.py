from dotenv import load_dotenv
import anthropic
from schema import get_schema  # this is the function we created

load_dotenv()
client = anthropic.Anthropic()
MODEL = "claude-haiku-5-5"

SYSTEM_PROMPT = """You are a data analyst. Write a single DuckDB SQL query that answers the user's question.
Use only the tables and columns listed in the schema.
Return only the SQL query, with no explanation and no markdown formatting.
"""

def question_to_sql(question):
    """Sends the schema + question to Claude and returns he SQL it writes."""
    schema = get_schema()
    response = client.messages.create(
        model=MODEL,
        max_tokens=1000,
        system=SYSTEM_PROMPT,
        messages=[{"role": "user", "content": f"Schema:\n{schema}\n\nQuestion: {question}"}],
    )
    return response.content[0].text

if __name__ == "__main__":
    print(question_to_sql("How many orders were delivered?"))