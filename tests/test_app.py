from unittest.mock import Mock

import pytest

import app


@pytest.mark.parametrize(
    ("prediction", "expected_label"),
    [(1, "Негативный отзыв"), (2, "Позитивный отзыв")],
)
def test_predict_review(monkeypatch, prediction, expected_label):
    post = Mock()
    post.return_value.json.return_value = {"y": [prediction]}
    monkeypatch.setattr(app.requests, "post", post)

    assert app.predict_review("Good seller!") == expected_label
    assert post.call_args.kwargs["json"] == {"text": "Good seller!"}
    post.return_value.raise_for_status.assert_called_once()
