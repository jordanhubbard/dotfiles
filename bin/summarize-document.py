#!/usr/bin/env python3

"""
Summarize a document using Ollama API.
Supports PDF and text files.
"""

import sys
import os
import json
import requests
import pdfplumber

OLLAMA_SERVER = os.getenv("OLLAMA_SERVER", "localhost:11434")
OLLAMA_MODEL = os.getenv("OLLAMA_MODEL", "DeepSeek-R1")


def usage():
    print(f"Usage: {sys.argv[0]} <document> <prompt>", file=sys.stderr)
    print("  document      Path to PDF or text file", file=sys.stderr)
    print("  prompt        Prompt for summarization", file=sys.stderr)
    print("", file=sys.stderr)
    print("Environment variables:", file=sys.stderr)
    print("  OLLAMA_SERVER  Ollama server address (default: localhost:11434)", file=sys.stderr)
    print("  OLLAMA_MODEL   Model name (default: DeepSeek-R1)", file=sys.stderr)
    sys.exit(1)


def extract_document(document):
    """Extract text content from a document file."""
    if not os.path.exists(document):
        print(f"Error: File not found: {document}", file=sys.stderr)
        sys.exit(1)

    if not os.path.isfile(document):
        print(f"Error: Not a regular file: {document}", file=sys.stderr)
        sys.exit(1)

    file_extension = os.path.splitext(document)[1].lower()
    
    if file_extension == ".pdf":
        try:
            content = ""
            with pdfplumber.open(document) as pdf:
                for page in pdf.pages:
                    page_text = page.extract_text()
                    if page_text:
                        content += page_text + "\n"
            return content.strip()
        except Exception as e:
            print(f"Error reading PDF: {e}", file=sys.stderr)
            sys.exit(1)
    else:
        try:
            with open(document, "r", encoding="utf-8") as file:
                return file.read()
        except UnicodeDecodeError:
            # Try with different encoding
            try:
                with open(document, "r", encoding="latin-1") as file:
                    return file.read()
            except Exception as e:
                print(f"Error reading file: {e}", file=sys.stderr)
                sys.exit(1)
        except Exception as e:
            print(f"Error reading file: {e}", file=sys.stderr)
            sys.exit(1)


def send_to_ollama(document, prompt):
    """Send document and prompt to Ollama server and print the response."""
    url = f"http://{OLLAMA_SERVER}/api/generate"
    
    document_content = extract_document(document)
    full_prompt = f"{prompt}\n\n{document_content}"
    
    payload = {
        "model": OLLAMA_MODEL,
        "prompt": full_prompt,
        "stream": False
    }
    headers = {"Content-Type": "application/json"}

    try:
        response = requests.post(url, data=json.dumps(payload), headers=headers, timeout=300)
        response.raise_for_status()
        data = response.json()
        result = data.get("response", "No response from server.")
        print(result)
    except requests.exceptions.ConnectionError:
        print(f"Error: Cannot connect to Ollama server at {OLLAMA_SERVER}", file=sys.stderr)
        print("Make sure Ollama is running and the server address is correct.", file=sys.stderr)
        sys.exit(1)
    except requests.exceptions.Timeout:
        print("Error: Request to Ollama server timed out", file=sys.stderr)
        sys.exit(1)
    except requests.exceptions.RequestException as e:
        print(f"Error communicating with Ollama server: {e}", file=sys.stderr)
        sys.exit(1)


if __name__ == "__main__":
    if len(sys.argv) < 3:
        usage()

    document = sys.argv[1]
    summarize_prompt = " ".join(sys.argv[2:])
    
    if not summarize_prompt:
        print("Error: Prompt cannot be empty", file=sys.stderr)
        usage()
    
    send_to_ollama(document, summarize_prompt)
