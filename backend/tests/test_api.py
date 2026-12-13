import os
from pathlib import Path
import sys
from unittest.mock import AsyncMock, patch

from fastapi.testclient import TestClient

_BACKEND_DIR = Path(__file__).resolve().parents[1]
if str(_BACKEND_DIR) not in sys.path and str(_BACKEND_DIR.parent) not in sys.path:
    sys.path.insert(0, str(_BACKEND_DIR.parent))

try:
    from backend.app.main import (
        DEFAULT_GROQ_MODEL,
        EMOJI_RE,
        _MODERATION_AUDIT_LOG,
        app,
    )
except ModuleNotFoundError:
    from app.main import (
        DEFAULT_GROQ_MODEL,
        EMOJI_RE,
        _MODERATION_AUDIT_LOG,
        app,
    )

client = TestClient(app)


def _assert_no_emojis(text: str) -> None:
    assert not EMOJI_RE.search(text), f"Unexpected emoji found in: {text!r}"


def test_health_and_healthz_unified_model() -> None:
    old_key = os.environ.pop("GROQ_API_KEY", None)
    old_model = os.environ.pop("GROQ_MODEL", None)
    try:
        for path in ("/health", "/healthz"):
            response = client.get(path)
            assert response.status_code == 200
            data = response.json()
            assert data["status"] == "ok"
            assert data["service"] == "campuskart-ai"
            assert data["groq_configured"] is False
            assert data["model"] == DEFAULT_GROQ_MODEL
    finally:
        if old_key is not None:
            os.environ["GROQ_API_KEY"] = old_key
        if old_model is not None:
            os.environ["GROQ_MODEL"] = old_model


def test_description_validates_input() -> None:
    response = client.post("/api/v1/ai/generate-description", json={"item_title": "x"})
    assert response.status_code == 422


def test_description_offline_fallback_and_contact_stripping() -> None:
    old_key = os.environ.pop("GROQ_API_KEY", None)
    try:
        response = client.post(
            "/api/v1/ai/generate-description",
            json={
                "item_title": "Engineering Mathematics +91 98765 43210",
                "category": "Books",
                "condition": "Good",
                "price": 250,
                "additional_notes": "Call 9876543210 or email rahul@buest.edu.in",
            },
        )
        assert response.status_code == 200
        data = response.json()
        assert "98765" not in data["enhanced_title"]
        assert "9876543210" not in data["generated_description"]
        assert "rahul@buest.edu.in" not in data["generated_description"]
        assert "[contact removed]" in data["generated_description"]
        assert len(data["suggested_tags"]) == 3
        _assert_no_emojis(data["enhanced_title"])
        _assert_no_emojis(data["generated_description"])
    finally:
        if old_key is not None:
            os.environ["GROQ_API_KEY"] = old_key


def test_smart_replies_fallback_and_stripping() -> None:
    old_key = os.environ.pop("GROQ_API_KEY", None)
    try:
        for is_seller in (True, False):
            response = client.post(
                "/api/v1/ai/smart-replies",
                json={
                    "last_message": "Can we finalize? Call 9876543210",
                    "item_title": "Casio fx-991EX Calculator",
                    "item_price": 700,
                    "is_seller": is_seller,
                },
            )
            assert response.status_code == 200
            data = response.json()
            assert len(data["suggestions"]) == 3
            for reply in data["suggestions"]:
                _assert_no_emojis(reply)
                assert "9876543210" not in reply
    finally:
        if old_key is not None:
            os.environ["GROQ_API_KEY"] = old_key


def test_smart_replies_validates_input() -> None:
    response = client.post(
        "/api/v1/ai/smart-replies",
        json={"last_message": "", "item_title": "A", "item_price": -10},
    )
    assert response.status_code == 422


def test_llm_output_is_sanitized_of_emojis_and_phone_numbers() -> None:
    mock_payload = {
        "enhanced_title": "Casio Calculator \u2728 Call 9816012345",
        "generated_description": "Great condition \U0001f389 ping me at +91 98160-12345 or @rahul_buest",
        "suggested_tags": ["Electronics \u2728", "Calculator", "BUEST"],
    }
    target = "backend.app.main.complete_json"
    try:
        import backend.app.main  # noqa: F401
    except ModuleNotFoundError:
        target = "app.main.complete_json"

    with patch(target, new=AsyncMock(return_value=mock_payload)):
        response = client.post(
            "/api/v1/ai/generate-description",
            json={
                "item_title": "Casio Calculator",
                "category": "Electronics",
                "condition": "Like New",
                "price": 800,
            },
        )
    assert response.status_code == 200
    data = response.json()
    _assert_no_emojis(data["enhanced_title"])
    _assert_no_emojis(data["generated_description"])
    assert "9816012345" not in data["enhanced_title"]
    assert "98160-12345" not in data["generated_description"]
    assert "@rahul_buest" not in data["generated_description"]
    for tag in data["suggested_tags"]:
        _assert_no_emojis(tag)


def test_price_suggest_with_and_without_original_price() -> None:
    old_key = os.environ.pop("GROQ_API_KEY", None)
    try:
        resp1 = client.post(
            "/api/v1/ai/price-suggest",
            json={
                "item_title": "Casio fx-991EX Scientific Calculator",
                "category": "Electronics",
                "condition": "Like New",
                "original_price_inr": 1400,
            },
        )
        assert resp1.status_code == 200
        d1 = resp1.json()
        assert 0 < d1["min_inr"] <= d1["recommended_inr"] <= d1["max_inr"]
        _assert_no_emojis(d1["rationale"])

        resp2 = client.post(
            "/api/v1/ai/price-suggest",
            json={
                "item_title": "Data Structures Textbook",
                "category": "Books",
                "condition": "Good",
            },
        )
        assert resp2.status_code == 200
        d2 = resp2.json()
        assert 0 < d2["min_inr"] <= d2["recommended_inr"] <= d2["max_inr"]
        _assert_no_emojis(d2["rationale"])
    finally:
        if old_key is not None:
            os.environ["GROQ_API_KEY"] = old_key


def test_price_suggest_validates_input() -> None:
    response = client.post(
        "/api/v1/ai/price-suggest",
        json={"item_title": "x", "category": "B", "condition": "G", "original_price_inr": 0},
    )
    assert response.status_code == 422


def test_moderate_listing_safe_contact_and_prohibited() -> None:
    old_key = os.environ.pop("GROQ_API_KEY", None)
    try:
        safe_resp = client.post(
            "/api/v1/ai/moderate-listing",
            json={
                "title": "Hero Sprint Cycle 26T",
                "description": "Well maintained bicycle, front disc brake, available near Block A Hostel.",
                "category": "Cycles",
                "price": 4200,
            },
        )
        assert safe_resp.status_code == 200
        safe_data = safe_resp.json()
        assert safe_data["is_safe"] is True
        assert safe_data["risk_level"] == "low"
        assert safe_data["flags"] == []

        contact_resp = client.post(
            "/api/v1/ai/moderate-listing",
            json={
                "title": "DBMS Textbook",
                "description": "Message me on 98765 43210 or https://wa.me/919876543210 for pickup.",
                "category": "Books",
                "price": 300,
            },
        )
        assert contact_resp.status_code == 200
        contact_data = contact_resp.json()
        assert contact_data["risk_level"] == "medium"
        assert "embedded_contact_info" in contact_data["flags"]
        assert "98765 43210" not in contact_data["sanitized_description"]
        assert "wa.me" not in contact_data["sanitized_description"]
        assert "[contact removed]" in contact_data["sanitized_description"]

        prohibited_resp = client.post(
            "/api/v1/ai/moderate-listing",
            json={
                "title": "Pocket Knife and Vape Kit",
                "description": "Selling brand new vape pod and pocket knife.",
                "category": "General",
                "price": 900,
            },
        )
        assert prohibited_resp.status_code == 200
        prohibited_data = prohibited_resp.json()
        assert prohibited_data["is_safe"] is False
        assert prohibited_data["risk_level"] == "high"
        assert "prohibited_campus_item" in prohibited_data["flags"]
    finally:
        if old_key is not None:
            os.environ["GROQ_API_KEY"] = old_key


def test_chat_summary_extracts_price_and_meetup_spot() -> None:
    old_key = os.environ.pop("GROQ_API_KEY", None)
    try:
        response = client.post(
            "/api/v1/ai/chat-summary",
            json={
                "item_title": "Mini Drafter",
                "messages": [
                    {"sender": "Buyer", "text": "Is the drafter available? Can you do ₹350?"},
                    {"sender": "Seller", "text": "Make it ₹400 and we have a deal. Call 9876543210."},
                    {"sender": "Buyer", "text": "Ok done for ₹400, let us meet at Central Library at 4 PM."},
                ],
            },
        )
        assert response.status_code == 200
        data = response.json()
        assert data["agreed_price_inr"] == 400.0
        assert data["suggested_meetup_spot"] == "Central Library"
        assert "9876543210" not in data["summary"]
        _assert_no_emojis(data["summary"])
    finally:
        if old_key is not None:
            os.environ["GROQ_API_KEY"] = old_key


def test_chat_summary_validates_empty_messages() -> None:
    response = client.post(
        "/api/v1/ai/chat-summary",
        json={"item_title": "Mini Drafter", "messages": []},
    )
    assert response.status_code == 422


def test_campus_meetup_spots() -> None:
    response = client.get("/api/v1/campus/meetup-spots")
    assert response.status_code == 200
    data = response.json()
    assert data["campus"] == "BUEST, Baddi"
    names = {spot["name"] for spot in data["spots"]}
    expected = {
        "Central Library",
        "Cafeteria Block",
        "Block A/B Hostel Gate",
        "Admin Block Courtyard",
        "CSE Block Atrium",
    }
    assert expected.issubset(names)
    for spot in data["spots"]:
        assert spot["timings"]
        assert spot["safety_note"]
        _assert_no_emojis(spot["name"])
        _assert_no_emojis(spot["safety_note"])


def test_admin_analytics_and_moderation_review_flow() -> None:
    _MODERATION_AUDIT_LOG.clear()
    old_admin_key = os.environ.pop("ADMIN_API_KEY", None)
    try:
        # Open demo mode works without headers when ADMIN_API_KEY is unset
        analytics_resp = client.get("/api/v1/admin/analytics")
        assert analytics_resp.status_code == 200
        a_data = analytics_resp.json()
        assert a_data["auth_mode"] == "open_demo"
        assert a_data["total_active_listings"] > 0
        assert len(a_data["category_distribution"]) >= 4

        review_resp = client.post(
            "/api/v1/admin/moderation-review",
            json={
                "listing_id": "lst-101",
                "action": "flag",
                "reason": "Contains phone number in description",
                "moderator_id": "mod-23ucs102",
                "listing_title": "Lab Coat",
                "listing_description": "Call 9876543210 for lab coat",
                "category": "Lab Kits",
                "price": 250,
            },
        )
        assert review_resp.status_code == 200
        r_data = review_resp.json()
        assert r_data["resulting_status"] == "flagged"
        assert r_data["ai_assessment"] is not None
        assert "embedded_phone_number" in r_data["ai_assessment"]["flags"]

        analytics_after = client.get("/api/v1/admin/analytics").json()
        assert analytics_after["moderation_actions_recorded"] == 1

        # Protected mode when ADMIN_API_KEY is configured
        os.environ["ADMIN_API_KEY"] = "buest-secret-key"
        unauth = client.get("/api/v1/admin/analytics")
        assert unauth.status_code == 401

        wrong_key = client.get("/api/v1/admin/analytics", headers={"X-Admin-Key": "wrong"})
        assert wrong_key.status_code == 401

        valid_key = client.get("/api/v1/admin/analytics", headers={"X-Admin-Key": "buest-secret-key"})
        assert valid_key.status_code == 200
        assert valid_key.json()["auth_mode"] == "api_key"

        forged_bearer = client.post(
            "/api/v1/admin/moderation-review",
            headers={"Authorization": "Bearer forged-random-token-1234"},
            json={
                "listing_id": "lst-102",
                "action": "approve",
                "reason": "Verified textbook listing",
            },
        )
        assert forged_bearer.status_code == 401

        valid_bearer = client.post(
            "/api/v1/admin/moderation-review",
            headers={"Authorization": "Bearer buest-secret-key"},
            json={
                "listing_id": "lst-102",
                "action": "approve",
                "reason": "Verified textbook listing",
            },
        )
        assert valid_bearer.status_code == 200
        assert valid_bearer.json()["resulting_status"] == "active"
    finally:
        if old_admin_key is not None:
            os.environ["ADMIN_API_KEY"] = old_admin_key
        else:
            os.environ.pop("ADMIN_API_KEY", None)


def test_admin_moderation_review_validates_action() -> None:
    response = client.post(
        "/api/v1/admin/moderation-review",
        json={"listing_id": "lst-999", "action": "delete_all", "reason": "invalid action"},
    )
    assert response.status_code == 422


if __name__ == "__main__":
    tests = [
        test_health_and_healthz_unified_model,
        test_description_validates_input,
        test_description_offline_fallback_and_contact_stripping,
        test_smart_replies_fallback_and_stripping,
        test_smart_replies_validates_input,
        test_llm_output_is_sanitized_of_emojis_and_phone_numbers,
        test_price_suggest_with_and_without_original_price,
        test_price_suggest_validates_input,
        test_moderate_listing_safe_contact_and_prohibited,
        test_chat_summary_extracts_price_and_meetup_spot,
        test_chat_summary_validates_empty_messages,
        test_campus_meetup_spots,
        test_admin_analytics_and_moderation_review_flow,
        test_admin_moderation_review_validates_action,
    ]
    for fn in tests:
        fn()
        print(f"PASS: {fn.__name__}")
    print(f"All {len(tests)} tests passed.")
