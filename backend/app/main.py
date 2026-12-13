from datetime import datetime, timezone
import json
import os
import re
import secrets
from typing import Any, Optional
import uuid

from dotenv import load_dotenv
from fastapi import Depends, FastAPI, Header, HTTPException, status
from fastapi.middleware.cors import CORSMiddleware
from groq import AsyncGroq

from .schemas import (
    AdminAnalyticsResponse,
    CategoryMetric,
    ChatSummaryRequest,
    ChatSummaryResponse,
    GenerateDescriptionRequest,
    GenerateDescriptionResponse,
    MeetupSpot,
    MeetupSpotsResponse,
    ModerateListingRequest,
    ModerateListingResponse,
    ModerationReviewRequest,
    ModerationReviewResponse,
    PriceSuggestRequest,
    PriceSuggestResponse,
    SmartReplyRequest,
    SmartReplyResponse,
)

# Load environment variables from .env file
load_dotenv()

DEFAULT_GROQ_MODEL = "qwen/qwen3.8-27b"
CONTACT_PLACEHOLDER = "[contact removed]"

# Unicode pictograph/emoji ranges (preserves INR symbol U+20B9 and standard punctuation)
EMOJI_RE = re.compile(
    "["
    "\U0001F1E6-\U0001F1FF"
    "\U0001F300-\U0001FAFF"
    "\U00002600-\U000027BF"
    "\U000023E9-\U000023FA"
    "\U00002B50-\U00002B55"
    "\U0000200D"
    "\U0000FE0F"
    "]+",
    flags=re.UNICODE,
)

EMAIL_RE = re.compile(r"\b[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}\b")
SOCIAL_URL_RE = re.compile(
    r"https?://(?:wa\.me|api\.whatsapp\.com|chat\.whatsapp\.com|t\.me|telegram\.me|instagram\.com|ig\.me|snapchat\.com)/\S+",
    flags=re.IGNORECASE,
)
GENERAL_URL_RE = re.compile(r"https?://\S+", flags=re.IGNORECASE)
PHONE_CANDIDATE_RE = re.compile(
    r"(?<!\w)(?:\+?\d{1,3}[\s.-]?)?(?:\(?\d{2,5}\)?[\s.-]?){2,5}\d{2,5}(?!\w)"
)
SOCIAL_HANDLE_RE = re.compile(r"(?<!\w)@[A-Za-z0-9_.]{3,30}\b")
MULTISPACE_RE = re.compile(r"[ \t]{2,}")

PROHIBITED_PATTERNS = [
    re.compile(
        r"\b(weapon|weapons|knife|knives|dagger|firearm|gun|pistol|ammunition|ammo|pepper\s*spray|taser)\b",
        re.IGNORECASE,
    ),
    re.compile(
        r"\b(drug|drugs|narcotic|weed|marijuana|cannabis|ganja|hash|cocaine|lsd|ecstasy|steroid)\b",
        re.IGNORECASE,
    ),
    re.compile(
        r"\b(alcohol|liquor|beer|whisky|whiskey|vodka|rum|vape|vaping|e-cigarette|juul|cigarette|cigarettes|tobacco|hookah)\b",
        re.IGNORECASE,
    ),
    re.compile(
        r"\b(leaked\s*(?:exam|paper|question)|exam\s*leak|fake\s*(?:id|degree|certificate)|forged|stolen|pirated\s*(?:key|software|account))\b",
        re.IGNORECASE,
    ),
]

SCAM_PATTERNS = [
    re.compile(
        r"\b(pay\s*advance|send\s*advance|advance\s*deposit|upi\s*before\s*meetup|crypto\s*giveaway|guaranteed\s*profit|earn\s*daily|free\s*money)\b",
        re.IGNORECASE,
    ),
    re.compile(
        r"\b(work\s*from\s*home\s*offer|bit\.ly|tinyurl\.com|join\s*telegram\s*channel)\b",
        re.IGNORECASE,
    ),
]

SPAM_PATTERNS = [
    re.compile(
        r"\b(dm\s*(?:me\s*)?(?:on|at)\s*(?:whatsapp|wa|insta|instagram|telegram|tg|snap)|whatsapp\s*(?:me|at|on)|call\s*me\s*at)\b",
        re.IGNORECASE,
    ),
    re.compile(r"(.)\1{6,}"),
]

PRICE_MENTION_RE = re.compile(
    r"(?:₹|rs\.?|inr)\s*(\d[\d,]{1,6}(?:\.\d{1,2})?)|(\d[\d,]{1,6})\s*(?:rs\.?|inr|rupees)\b",
    flags=re.IGNORECASE,
)
AGREEMENT_CUE_RE = re.compile(
    r"\b(ok|okay|deal|done|agreed|final|works|sure|fine|confirmed|take\s*it|accept|accepted|locked)\b",
    flags=re.IGNORECASE,
)

BUEST_MEETUP_SPOTS: list[MeetupSpot] = [
    MeetupSpot(
        id="spot-central-library",
        name="Central Library",
        area="Academic Spine, Ground Floor Entrance",
        timings="08:30 AM - 07:30 PM (Mon-Sat)",
        safety_note="High student footfall, security guard desk adjacent, ideal for testing electronics and inspecting textbooks.",
        is_cctv_covered=True,
    ),
    MeetupSpot(
        id="spot-cafeteria-block",
        name="Cafeteria Block",
        area="Main Student Plaza Courtyard",
        timings="08:00 AM - 08:30 PM (Daily)",
        safety_note="Well-lit open seating area with continuous peer presence; verify item condition before completing UPI or cash handoff.",
        is_cctv_covered=True,
    ),
    MeetupSpot(
        id="spot-hostel-gate",
        name="Block A/B Hostel Gate",
        area="Residential Zone Security Checkpoint",
        timings="07:00 AM - 09:30 PM (Daily)",
        safety_note="24x7 campus security barrier; best suited for evening handoffs of hostel essentials, cycles, and mattresses.",
        is_cctv_covered=True,
    ),
    MeetupSpot(
        id="spot-admin-courtyard",
        name="Admin Block Courtyard",
        area="Main Administration Building Front Porch",
        timings="09:00 AM - 05:30 PM (Mon-Fri)",
        safety_note="Quiet daytime zone near campus administration offices with full CCTV coverage and nearby power outlets for laptop checks.",
        is_cctv_covered=True,
    ),
    MeetupSpot(
        id="spot-cse-atrium",
        name="CSE Block Atrium",
        area="School of Engineering & Emerging Technologies Lobby",
        timings="08:30 AM - 06:00 PM (Mon-Sat)",
        safety_note="Convenient between lectures for calculators, drafters, lab coats, and department reference books.",
        is_cctv_covered=True,
    ),
]

MEETUP_SPOT_KEYWORDS: list[tuple[str, tuple[str, ...]]] = [
    ("Central Library", ("central library", "library")),
    ("Cafeteria Block", ("cafeteria block", "cafeteria", "canteen")),
    ("Block A/B Hostel Gate", ("hostel gate", "block a", "block b", "hostel")),
    ("Admin Block Courtyard", ("admin block courtyard", "admin block", "admin courtyard")),
    ("CSE Block Atrium", ("cse block atrium", "cse block", "cse atrium", "seet")),
]

# In-memory audit trail for moderation reviews recorded during process lifetime
_MODERATION_AUDIT_LOG: list[dict[str, Any]] = []

app = FastAPI(title="CampusKart AI Backend", version="1.1.0")

_DEFAULT_CORS_ORIGINS = ",".join(
    [
        "https://campuskart-buest.web.app",
        "https://campuskart-buest-admin.web.app",
        "http://localhost:8000",
        "http://localhost:3000",
    ]
)
_cors_origins = [
    origin.strip()
    for origin in os.getenv("CORS_ORIGINS", _DEFAULT_CORS_ORIGINS).split(",")
    if origin.strip()
]

app.add_middleware(
    CORSMiddleware,
    allow_origins=_cors_origins,
    allow_origin_regex=None
    if "*" in _cors_origins
    else r"^https?://(localhost|127\.0\.0\.1)(:\d+)?$",
    allow_credentials="*" not in _cors_origins,
    allow_methods=["GET", "POST", "OPTIONS"],
    allow_headers=["Content-Type", "Authorization", "X-Admin-Key"],
)


def get_groq_api_key() -> Optional[str]:
    key = os.getenv("GROQ_API_KEY", "").strip()
    return key if key and key != "your_groq_api_key_here" else None


def get_groq_model() -> str:
    return os.getenv("GROQ_MODEL", DEFAULT_GROQ_MODEL).strip() or DEFAULT_GROQ_MODEL


def groq_client() -> AsyncGroq:
    api_key = get_groq_api_key()
    if not api_key:
        raise HTTPException(
            status_code=status.HTTP_503_SERVICE_UNAVAILABLE,
            detail="GROQ_API_KEY is not set in backend/.env",
        )
    return AsyncGroq(api_key=api_key)


def strip_emojis(text: str) -> str:
    cleaned = EMOJI_RE.sub("", text)
    return MULTISPACE_RE.sub(" ", cleaned).strip()


def strip_contact_info(text: str) -> tuple[str, list[str]]:
    """Strip phone numbers, emails, and external social handles/links per SRS Section 13."""
    flags: list[str] = []
    result = text

    if SOCIAL_URL_RE.search(result):
        flags.append("external_contact_link")
        result = SOCIAL_URL_RE.sub(CONTACT_PLACEHOLDER, result)

    if EMAIL_RE.search(result):
        flags.append("embedded_email")
        result = EMAIL_RE.sub(CONTACT_PLACEHOLDER, result)

    def _replace_phone(match: re.Match[str]) -> str:
        candidate = match.group(0)
        digit_count = sum(1 for ch in candidate if ch.isdigit())
        if 10 <= digit_count <= 15:
            if "embedded_phone_number" not in flags:
                flags.append("embedded_phone_number")
            return CONTACT_PLACEHOLDER
        return candidate

    result = PHONE_CANDIDATE_RE.sub(_replace_phone, result)

    if SOCIAL_HANDLE_RE.search(result):
        flags.append("embedded_social_handle")
        result = SOCIAL_HANDLE_RE.sub(CONTACT_PLACEHOLDER, result)

    result = MULTISPACE_RE.sub(" ", result).strip()
    return result, flags


def sanitize_copy(text: str) -> str:
    no_emoji = strip_emojis(text)
    sanitized, _ = strip_contact_info(no_emoji)
    return sanitized


def _extract_json_object(raw_content: str) -> dict[str, Any]:
    text = (raw_content or "").strip()
    if text.startswith("```"):
        text = re.sub(r"^```(?:json)?\s*|\s*```$", "", text, flags=re.IGNORECASE | re.DOTALL).strip()
    if not text:
        return {}
    try:
        parsed = json.loads(text)
        return parsed if isinstance(parsed, dict) else {}
    except json.JSONDecodeError:
        return {}


async def complete_json(system_prompt: str, user_prompt: str, max_tokens: int = 350) -> dict[str, Any]:
    api_key = get_groq_api_key()
    if not api_key:
        # Graceful offline fallback when GROQ_API_KEY is unset
        return {}

    try:
        model_name = get_groq_model()
        response = await groq_client().chat.completions.create(
            model=model_name,
            messages=[
                {"role": "system", "content": system_prompt},
                {"role": "user", "content": user_prompt},
            ],
            temperature=0.3,
            max_tokens=max_tokens,
            response_format={"type": "json_object"},
        )
        return _extract_json_object(response.choices[0].message.content or "")
    except HTTPException:
        raise
    except Exception as exc:
        # Secure error response — prevents leaking internal server paths or headers
        raise HTTPException(
            status_code=status.HTTP_502_BAD_GATEWAY,
            detail="AI service request could not be completed. Please verify API quotas.",
        ) from exc


def _verify_configured_secret(candidate: str, expected: str) -> bool:
    """Constant-time comparison against configured admin credential."""
    cleaned = candidate.strip()
    if not cleaned or not expected:
        return False
    return secrets.compare_digest(cleaned, expected)


async def verify_admin_access(
    x_admin_key: Optional[str] = Header(default=None, alias="X-Admin-Key"),
    authorization: Optional[str] = Header(default=None, alias="Authorization"),
) -> str:
    """
    X-Admin-Key / Bearer token authentication guard.
    - When ADMIN_API_KEY is configured in environment, valid X-Admin-Key or Bearer
      token matching ADMIN_API_KEY via constant-time compare is required.
    - When ADMIN_API_KEY is unset (open demo mode), unauthenticated requests fall
      back to open_demo while forged/empty auth headers are still rejected.
    """
    configured_key = os.getenv("ADMIN_API_KEY", "").strip()

    if authorization is not None:
        if not authorization.startswith("Bearer "):
            raise HTTPException(
                status_code=status.HTTP_401_UNAUTHORIZED,
                detail="Authorization header must use Bearer scheme.",
            )
        token = authorization[len("Bearer ") :].strip()
        if not token:
            raise HTTPException(
                status_code=status.HTTP_401_UNAUTHORIZED,
                detail="Invalid or empty Bearer token.",
            )
        if configured_key:
            if not _verify_configured_secret(token, configured_key):
                raise HTTPException(
                    status_code=status.HTTP_401_UNAUTHORIZED,
                    detail="Invalid Bearer credential.",
                )
            return "bearer_token"
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Bearer authentication requires ADMIN_API_KEY verification on server.",
        )

    if x_admin_key is not None:
        if not x_admin_key.strip():
            raise HTTPException(
                status_code=status.HTTP_401_UNAUTHORIZED,
                detail="Empty X-Admin-Key credential.",
            )
        if configured_key and not _verify_configured_secret(x_admin_key, configured_key):
            raise HTTPException(
                status_code=status.HTTP_401_UNAUTHORIZED,
                detail="Invalid X-Admin-Key credential.",
            )
        if not configured_key:
            raise HTTPException(
                status_code=status.HTTP_401_UNAUTHORIZED,
                detail="ADMIN_API_KEY is not configured on server.",
            )
        return "api_key"

    if configured_key:
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Admin credentials required (X-Admin-Key or Bearer token).",
        )

    return "open_demo"


@app.get("/health")
@app.get("/healthz")
async def health() -> dict[str, Any]:
    has_key = bool(get_groq_api_key())
    return {
        "status": "ok",
        "service": "campuskart-ai",
        "groq_configured": has_key,
        "model": get_groq_model(),
    }


@app.post("/api/v1/ai/generate-description", response_model=GenerateDescriptionResponse)
async def generate_description(payload: GenerateDescriptionRequest) -> GenerateDescriptionResponse:
    system_prompt = (
        "You are an expert student marketplace copywriter for a university campus. "
        "Create an enticing, honest, and structured listing description. "
        "Do NOT include emojis, phone numbers, email addresses, or external messaging handles. "
        "Return ONLY JSON with these exact keys: 'enhanced_title', 'generated_description', 'suggested_tags' (list of 3 strings)."
    )
    clean_title_input = sanitize_copy(payload.item_title)
    clean_notes_input = sanitize_copy(payload.additional_notes or "none")
    user_prompt = (
        f"Item: {clean_title_input}; Category: {payload.category}; "
        f"Condition: {payload.condition}; Price: INR {payload.price}; "
        f"Notes: {clean_notes_input}"
    )

    data = await complete_json(system_prompt, user_prompt)
    if data and "enhanced_title" in data and "generated_description" in data:
        raw_tags = data.get("suggested_tags") or [payload.category, payload.condition, "CampusVerified"]
        clean_tags = [sanitize_copy(str(tag)) for tag in raw_tags if sanitize_copy(str(tag))][:3]
        if not clean_tags:
            clean_tags = [payload.category, payload.condition, "CampusVerified"]
        return GenerateDescriptionResponse(
            enhanced_title=sanitize_copy(str(data["enhanced_title"])) or f"{clean_title_input} (Verified Condition)",
            generated_description=sanitize_copy(str(data["generated_description"])),
            suggested_tags=clean_tags,
        )

    # Smart offline fallback if GROQ_API_KEY not configured yet
    notes_suffix = f" Note: {clean_notes_input}." if payload.additional_notes and clean_notes_input != "none" else ""
    return GenerateDescriptionResponse(
        enhanced_title=f"{clean_title_input} (Verified Condition)",
        generated_description=(
            f"Genuine {clean_title_input} in {payload.condition} condition. "
            f"Ideal for BUEST campus students. Asking price ₹{payload.price:,.0f} (open to reasonable campus offers). "
            f"Available for immediate in-person pickup on campus.{notes_suffix}"
        ),
        suggested_tags=[
            sanitize_copy(payload.category) or "Campus",
            sanitize_copy(payload.condition) or "Used",
            "CampusVerified",
        ],
    )


@app.post("/api/v1/ai/smart-replies", response_model=SmartReplyResponse)
async def smart_replies(payload: SmartReplyRequest) -> SmartReplyResponse:
    system_prompt = (
        "You generate exactly three short, polite negotiation replies for a campus marketplace buyer/seller chat. "
        "Keep them brief (under 10 words each). "
        "Never include emojis, phone numbers, emails, or external links. "
        "Return ONLY JSON with a 'suggestions' key containing a list of 3 strings."
    )
    clean_last_msg = sanitize_copy(payload.last_message)
    clean_item_title = sanitize_copy(payload.item_title)
    user_prompt = (
        f"Item: {clean_item_title}; Asking price: INR {payload.item_price}; "
        f"Seller speaking: {payload.is_seller}; Last message: '{clean_last_msg}'"
    )

    fallback_suggestions = (
        [
            f"Yes, available for ₹{payload.item_price:,.0f}",
            "Can meet at the Central Library today",
            "Price is firm, thank you",
        ]
        if payload.is_seller
        else [
            f"Can you do ₹{max(10.0, payload.item_price * 0.9):,.0f}?",
            "Is this still available?",
            "Where on campus can we meet?",
        ]
    )

    data = await complete_json(system_prompt, user_prompt)
    if data and isinstance(data.get("suggestions"), list) and len(data["suggestions"]) == 3:
        cleaned = []
        for idx, item in enumerate(data["suggestions"]):
            sanitized = sanitize_copy(str(item))
            cleaned.append(sanitized if sanitized and sanitized != CONTACT_PLACEHOLDER else fallback_suggestions[idx])
        return SmartReplyResponse(suggestions=cleaned)

    return SmartReplyResponse(suggestions=fallback_suggestions)


def _round_inr(value: float) -> float:
    if value <= 50:
        return float(max(10, round(value / 5) * 5))
    if value <= 1000:
        return float(max(20, round(value / 10) * 10))
    return float(max(50, round(value / 50) * 50))


def _offline_price_suggestion(payload: PriceSuggestRequest) -> PriceSuggestResponse:
    title_lower = payload.item_title.lower()
    category_lower = payload.category.lower()

    if payload.original_price_inr is not None:
        base_new_price = payload.original_price_inr
        price_basis = f"based on original retail price ₹{base_new_price:,.0f}"
    else:
        if any(k in title_lower for k in ("macbook", "thinkpad", "laptop", "ipad")):
            base_new_price = 42000.0
        elif any(k in title_lower for k in ("phone", "smartphone", "tablet", "monitor")):
            base_new_price = 16000.0
        elif any(k in title_lower for k in ("cycle", "bicycle", "hero", "firefox", "btwin")):
            base_new_price = 7500.0
        elif any(k in title_lower for k in ("calculator", "casio", "fx-991")):
            base_new_price = 1350.0
        elif any(k in title_lower for k in ("drafter", "lab coat", "apron", "kit")):
            base_new_price = 850.0
        elif "electronic" in category_lower:
            base_new_price = 3500.0
        elif "cycle" in category_lower or "transport" in category_lower or "sport" in category_lower:
            base_new_price = 5500.0
        elif "book" in category_lower or "notes" in category_lower:
            base_new_price = 550.0
        elif "hostel" in category_lower or "furniture" in category_lower:
            base_new_price = 1400.0
        else:
            base_new_price = 1200.0
        price_basis = f"estimated from campus {payload.category} benchmarks"

    cond = payload.condition.lower()
    if "new" in cond or "mint" in cond:
        min_factor, rec_factor, max_factor = 0.70, 0.78, 0.88
    elif "fair" in cond or "heavy" in cond or "poor" in cond:
        min_factor, rec_factor, max_factor = 0.32, 0.42, 0.52
    else:
        # Good / Used default
        min_factor, rec_factor, max_factor = 0.48, 0.58, 0.68

    min_inr = _round_inr(base_new_price * min_factor)
    recommended_inr = max(min_inr, _round_inr(base_new_price * rec_factor))
    max_inr = max(recommended_inr, _round_inr(base_new_price * max_factor))

    return PriceSuggestResponse(
        min_inr=min_inr,
        recommended_inr=recommended_inr,
        max_inr=max_inr,
        rationale=(
            f"Recommended ₹{recommended_inr:,.0f} ({payload.condition} condition), {price_basis}. "
            f"Listing within ₹{min_inr:,.0f}-₹{max_inr:,.0f} typically attracts quick BUEST campus offers."
        ),
    )


@app.post("/api/v1/ai/price-suggest", response_model=PriceSuggestResponse)
async def price_suggest(payload: PriceSuggestRequest) -> PriceSuggestResponse:
    system_prompt = (
        "You are a student campus marketplace pricing advisor for an Indian university (BUEST). "
        "Estimate fair second-hand INR prices for student peer-to-peer sales. "
        "Never include emojis or phone numbers. "
        "Return ONLY JSON with exact keys: 'min_inr' (number), 'recommended_inr' (number), "
        "'max_inr' (number), and 'rationale' (1-2 concise sentences)."
    )
    user_prompt = (
        f"Item: {sanitize_copy(payload.item_title)}; Category: {payload.category}; "
        f"Condition: {payload.condition}; Original retail INR: {payload.original_price_inr or 'unknown'}"
    )

    data = await complete_json(system_prompt, user_prompt)
    if data and all(k in data for k in ("min_inr", "recommended_inr", "max_inr", "rationale")):
        try:
            min_v = float(data["min_inr"])
            rec_v = float(data["recommended_inr"])
            max_v = float(data["max_inr"])
            if min_v > 0 and rec_v > 0 and max_v > 0:
                ordered = sorted([min_v, rec_v, max_v])
                return PriceSuggestResponse(
                    min_inr=_round_inr(ordered[0]),
                    recommended_inr=_round_inr(ordered[1]),
                    max_inr=_round_inr(ordered[2]),
                    rationale=sanitize_copy(str(data["rationale"])),
                )
        except (TypeError, ValueError):
            pass

    return _offline_price_suggestion(payload)


def _deterministic_moderation(payload: ModerateListingRequest) -> ModerateListingResponse:
    combined_text = f"{payload.title} {payload.description}"
    flags: list[str] = []

    for pattern in PROHIBITED_PATTERNS:
        if pattern.search(combined_text):
            if "prohibited_campus_item" not in flags:
                flags.append("prohibited_campus_item")

    for pattern in SCAM_PATTERNS:
        if pattern.search(combined_text):
            if "scam_or_advance_payment_risk" not in flags:
                flags.append("scam_or_advance_payment_risk")

    for pattern in SPAM_PATTERNS:
        if pattern.search(combined_text):
            if "spam_pattern" not in flags:
                flags.append("spam_pattern")

    _, title_contact_flags = strip_contact_info(payload.title)
    sanitized_desc, desc_contact_flags = strip_contact_info(strip_emojis(payload.description))
    for flag in title_contact_flags + desc_contact_flags:
        if flag not in flags:
            flags.append(flag)
    if title_contact_flags or desc_contact_flags:
        if "embedded_contact_info" not in flags:
            flags.append("embedded_contact_info")

    if GENERAL_URL_RE.search(sanitized_desc) or GENERAL_URL_RE.search(payload.title):
        if "external_url" not in flags:
            flags.append("external_url")

    if payload.price < 5:
        flags.append("suspicious_low_price")

    high_risk_flags = {"prohibited_campus_item", "scam_or_advance_payment_risk"}
    unsafe_medium_flags = {"spam_pattern", "external_url"}

    if any(f in high_risk_flags for f in flags):
        risk_level = "high"
        is_safe = False
    elif flags:
        risk_level = "medium"
        is_safe = not any(f in unsafe_medium_flags for f in flags)
    else:
        risk_level = "low"
        is_safe = True

    return ModerateListingResponse(
        is_safe=is_safe,
        risk_level=risk_level,  # type: ignore[arg-type]
        flags=flags,
        sanitized_description=sanitized_desc,
    )


@app.post("/api/v1/ai/moderate-listing", response_model=ModerateListingResponse)
async def moderate_listing(payload: ModerateListingRequest) -> ModerateListingResponse:
    baseline = _deterministic_moderation(payload)

    if get_groq_api_key() and baseline.risk_level != "high":
        system_prompt = (
            "You are a trust and safety moderator for a university student marketplace. "
            "Check for prohibited campus items (weapons, drugs, alcohol, tobacco, leaked exams, stolen goods), "
            "advance-payment scams, spam, or off-platform contact solicitation. "
            "Never include emojis. "
            "Return ONLY JSON with keys: 'is_safe' (bool), 'risk_level' ('low'|'medium'|'high'), 'flags' (list of short snake_case strings)."
        )
        user_prompt = (
            f"Title: {sanitize_copy(payload.title)}; Category: {payload.category}; "
            f"Price INR: {payload.price}; Description: {baseline.sanitized_description}"
        )
        data = await complete_json(system_prompt, user_prompt)
        if data:
            merged_flags = list(baseline.flags)
            for raw_flag in data.get("flags") or []:
                clean_flag = sanitize_copy(str(raw_flag)).lower().replace(" ", "_")
                if clean_flag and clean_flag not in merged_flags:
                    merged_flags.append(clean_flag)

            ai_risk = str(data.get("risk_level", baseline.risk_level)).lower()
            rank = {"low": 0, "medium": 1, "high": 2}
            final_risk = ai_risk if rank.get(ai_risk, 0) > rank[baseline.risk_level] else baseline.risk_level
            final_safe = baseline.is_safe and bool(data.get("is_safe", True)) and final_risk != "high"
            return ModerateListingResponse(
                is_safe=final_safe,
                risk_level=final_risk,  # type: ignore[arg-type]
                flags=merged_flags,
                sanitized_description=baseline.sanitized_description,
            )

    return baseline


def _detect_meetup_spot(text: str) -> Optional[str]:
    lowered = text.lower()
    for canonical, keywords in MEETUP_SPOT_KEYWORDS:
        if any(keyword in lowered for keyword in keywords):
            return canonical
    return None


def _extract_agreed_price(messages: list[str]) -> Optional[float]:
    agreed_candidate: Optional[float] = None
    latest_candidate: Optional[float] = None
    for idx, msg in enumerate(messages):
        matches = PRICE_MENTION_RE.findall(msg)
        parsed_prices: list[float] = []
        for g1, g2 in matches:
            raw = (g1 or g2).replace(",", "")
            try:
                val = float(raw)
                if val > 0:
                    parsed_prices.append(val)
            except ValueError:
                continue
        if parsed_prices:
            latest_candidate = parsed_prices[-1]
            if AGREEMENT_CUE_RE.search(msg):
                agreed_candidate = parsed_prices[-1]
            elif idx + 1 < len(messages) and AGREEMENT_CUE_RE.search(messages[idx + 1]):
                agreed_candidate = parsed_prices[-1]
    return agreed_candidate if agreed_candidate is not None else latest_candidate


def _offline_chat_summary(payload: ChatSummaryRequest) -> ChatSummaryResponse:
    texts = [sanitize_copy(m.text) for m in payload.messages]
    combined = " ".join(texts)
    agreed_price = _extract_agreed_price(texts)
    meetup_spot = _detect_meetup_spot(" ".join(reversed(texts)))
    if meetup_spot is None:
        meetup_spot = _detect_meetup_spot(combined)

    parts = [f"Negotiation on {sanitize_copy(payload.item_title)} across {len(payload.messages)} messages."]
    if agreed_price is not None:
        parts.append(f"Latest discussed/agreed price: ₹{agreed_price:,.0f}.")
    if meetup_spot is not None:
        parts.append(f"Suggested campus meetup: {meetup_spot}.")
    else:
        parts.append("No specific campus meetup spot confirmed yet.")

    return ChatSummaryResponse(
        summary=sanitize_copy(" ".join(parts)),
        agreed_price_inr=agreed_price,
        suggested_meetup_spot=meetup_spot,
    )


@app.post("/api/v1/ai/chat-summary", response_model=ChatSummaryResponse)
async def chat_summary(payload: ChatSummaryRequest) -> ChatSummaryResponse:
    system_prompt = (
        "You summarize buyer-seller negotiations for a university campus marketplace (BUEST). "
        "Never include emojis, phone numbers, or emails. "
        "Return ONLY JSON with exact keys: 'summary' (1-2 concise sentences), "
        "'agreed_price_inr' (number or null), and 'suggested_meetup_spot' (string or null)."
    )
    transcript = "\n".join(
        f"{sanitize_copy(m.sender)}: {sanitize_copy(m.text)}" for m in payload.messages
    )
    user_prompt = f"Item: {sanitize_copy(payload.item_title)}\nMessages:\n{transcript}"

    data = await complete_json(system_prompt, user_prompt)
    if data and "summary" in data:
        agreed_price: Optional[float] = None
        if data.get("agreed_price_inr") is not None:
            try:
                val = float(data["agreed_price_inr"])
                if val > 0:
                    agreed_price = val
            except (TypeError, ValueError):
                agreed_price = None

        raw_spot = data.get("suggested_meetup_spot")
        spot = sanitize_copy(str(raw_spot)) if raw_spot else None
        return ChatSummaryResponse(
            summary=sanitize_copy(str(data["summary"])),
            agreed_price_inr=agreed_price,
            suggested_meetup_spot=spot or None,
        )

    return _offline_chat_summary(payload)


@app.get("/api/v1/campus/meetup-spots", response_model=MeetupSpotsResponse)
async def campus_meetup_spots() -> MeetupSpotsResponse:
    return MeetupSpotsResponse(
        campus="BUEST, Baddi",
        spots=BUEST_MEETUP_SPOTS,
    )


@app.get("/api/v1/admin/analytics", response_model=AdminAnalyticsResponse)
async def admin_analytics(auth_mode: str = Depends(verify_admin_access)) -> AdminAnalyticsResponse:
    flagged_actions = sum(1 for entry in _MODERATION_AUDIT_LOG if entry["action"] == "flag")
    removed_actions = sum(1 for entry in _MODERATION_AUDIT_LOG if entry["action"] == "remove")
    approved_actions = sum(1 for entry in _MODERATION_AUDIT_LOG if entry["action"] == "approve")

    base_active = max(0, 142 + approved_actions - removed_actions)
    base_flagged = max(0, 7 + flagged_actions - approved_actions - removed_actions)

    return AdminAnalyticsResponse(
        total_active_listings=base_active,
        flagged_queue_count=base_flagged,
        pending_reports_count=4,
        completed_deals_count=68,
        completed_deals_volume_inr=124500.0,
        verified_students_count=318,
        category_distribution=[
            CategoryMetric(category="Books", count=52, percentage=36.6),
            CategoryMetric(category="Electronics", count=34, percentage=23.9),
            CategoryMetric(category="Lab Kits & Drafters", count=24, percentage=16.9),
            CategoryMetric(category="Hostel Essentials", count=19, percentage=13.4),
            CategoryMetric(category="Cycles & Sports", count=13, percentage=9.2),
        ],
        ai_moderation_blocked_count=11 + removed_actions,
        moderation_actions_recorded=len(_MODERATION_AUDIT_LOG),
        generated_at=datetime.now(timezone.utc).isoformat(),
        auth_mode=auth_mode,
    )


@app.post("/api/v1/admin/moderation-review", response_model=ModerationReviewResponse)
async def admin_moderation_review(
    payload: ModerationReviewRequest,
    _auth_mode: str = Depends(verify_admin_access),
) -> ModerationReviewResponse:
    status_map = {
        "approve": "active",
        "flag": "flagged",
        "remove": "removed",
    }
    resulting_status = status_map[payload.action]

    ai_assessment: Optional[ModerateListingResponse] = None
    if payload.listing_title or payload.listing_description:
        ai_assessment = _deterministic_moderation(
            ModerateListingRequest(
                title=payload.listing_title or "Campus Listing",
                description=payload.listing_description or payload.reason,
                category=payload.category or "General",
                price=payload.price or 100.0,
            )
        )

    review_id = f"rev-{uuid.uuid4().hex[:10]}"
    recorded_at = datetime.now(timezone.utc).isoformat()
    clean_reason = sanitize_copy(payload.reason)
    clean_moderator = sanitize_copy(payload.moderator_id or "admin-console") or "admin-console"

    record = {
        "review_id": review_id,
        "listing_id": payload.listing_id,
        "action": payload.action,
        "resulting_status": resulting_status,
        "reason": clean_reason,
        "moderator_id": clean_moderator,
        "recorded_at": recorded_at,
    }
    _MODERATION_AUDIT_LOG.append(record)
    if len(_MODERATION_AUDIT_LOG) > 200:
        del _MODERATION_AUDIT_LOG[:-200]

    return ModerationReviewResponse(
        review_id=review_id,
        listing_id=payload.listing_id,
        action=payload.action,
        resulting_status=resulting_status,  # type: ignore[arg-type]
        reason=clean_reason,
        moderator_id=clean_moderator,
        recorded_at=recorded_at,
        ai_assessment=ai_assessment,
    )
