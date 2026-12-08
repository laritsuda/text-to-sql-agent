from dotenv import load_dotenv
import anthropic

load_dotenv()                    # reads .env and loads your API key
client = anthropic.Anthropic()   # finds ANTHROPIC_API_KEY automatically

response = client.messages.create(
    model="claude-haiku-5-5",    # small, cheap model, good for development
    max_tokens=100,              # maximum length of the reply
    messages=[{"role": "user", "content": "Hello! Reply in one short sentence."}],
)

print(response.content[0].text)  # the reply text