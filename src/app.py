import os

import gradio as gr
import requests
from dotenv import load_dotenv

load_dotenv()

MODEL_API_URL = os.environ["MODEL_API_URL"]


def predict_review(rev: str) -> str:
    response = requests.post(
        MODEL_API_URL,
        json={"text": rev},
    )
    response.raise_for_status()

    prediction = response.json()["y"][0]
    return "Позитивный отзыв" if prediction == 2 else "Негативный отзыв"


inter = gr.Interface(fn=predict_review, inputs="text", outputs="text")

if __name__ == "__main__":
    inter.launch()
