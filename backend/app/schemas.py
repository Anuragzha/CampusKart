from typing import Literal, Optional

from pydantic import BaseModel, Field


class GenerateDescriptionRequest(BaseModel):
    item_title: str = Field(min_length=3, max_length=80)
    category: str = Field(min_length=2, max_length=40)
    condition: str = Field(min_length=2, max_length=40)
    price: float = Field(gt=0)
    additional_notes: Optional[str] = Field(default=None, max_length=200)


class GenerateDescriptionResponse(BaseModel):
    enhanced_title: str
    generated_description: str
    suggested_tags: list[str]


class SmartReplyRequest(BaseModel):
    last_message: str = Field(min_length=1, max_length=300)
    item_title: str = Field(min_length=2, max_length=80)
    item_price: float = Field(gt=0)
    is_seller: bool = True


class SmartReplyResponse(BaseModel):
    suggestions: list[str] = Field(min_length=3, max_length=3)


class PriceSuggestRequest(BaseModel):
    item_title: str = Field(min_length=2, max_length=120)
    category: str = Field(min_length=2, max_length=40)
    condition: str = Field(min_length=2, max_length=40)
    original_price_inr: Optional[float] = Field(default=None, gt=0)


class PriceSuggestResponse(BaseModel):
    min_inr: float = Field(gt=0)
    recommended_inr: float = Field(gt=0)
    max_inr: float = Field(gt=0)
    rationale: str


class ModerateListingRequest(BaseModel):
    title: str = Field(min_length=2, max_length=120)
    description: str = Field(min_length=1, max_length=2000)
    category: str = Field(min_length=2, max_length=40)
    price: float = Field(gt=0)


class ModerateListingResponse(BaseModel):
    is_safe: bool
    risk_level: Literal["low", "medium", "high"]
    flags: list[str]
    sanitized_description: str


class ChatMessageInput(BaseModel):
    sender: str = Field(min_length=1, max_length=60)
    text: str = Field(min_length=1, max_length=1000)


class ChatSummaryRequest(BaseModel):
    messages: list[ChatMessageInput] = Field(min_length=1, max_length=50)
    item_title: str = Field(min_length=2, max_length=120)


class ChatSummaryResponse(BaseModel):
    summary: str
    agreed_price_inr: Optional[float] = None
    suggested_meetup_spot: Optional[str] = None


class MeetupSpot(BaseModel):
    id: str
    name: str
    area: str
    timings: str
    safety_note: str
    is_cctv_covered: bool = True


class MeetupSpotsResponse(BaseModel):
    campus: str
    spots: list[MeetupSpot]


class CategoryMetric(BaseModel):
    category: str
    count: int = Field(ge=0)
    percentage: float = Field(ge=0, le=100)


class AdminAnalyticsResponse(BaseModel):
    total_active_listings: int = Field(ge=0)
    flagged_queue_count: int = Field(ge=0)
    pending_reports_count: int = Field(ge=0)
    completed_deals_count: int = Field(ge=0)
    completed_deals_volume_inr: float = Field(ge=0)
    verified_students_count: int = Field(ge=0)
    category_distribution: list[CategoryMetric]
    ai_moderation_blocked_count: int = Field(ge=0)
    moderation_actions_recorded: int = Field(ge=0)
    generated_at: str
    auth_mode: str


class ModerationReviewRequest(BaseModel):
    listing_id: str = Field(min_length=1, max_length=80)
    action: Literal["approve", "flag", "remove"]
    reason: str = Field(min_length=3, max_length=300)
    moderator_id: Optional[str] = Field(default="admin-console", max_length=80)
    listing_title: Optional[str] = Field(default=None, max_length=120)
    listing_description: Optional[str] = Field(default=None, max_length=2000)
    category: Optional[str] = Field(default="General", max_length=40)
    price: Optional[float] = Field(default=None, gt=0)


class ModerationReviewResponse(BaseModel):
    review_id: str
    listing_id: str
    action: Literal["approve", "flag", "remove"]
    resulting_status: Literal["active", "flagged", "removed"]
    reason: str
    moderator_id: str
    recorded_at: str
    ai_assessment: Optional[ModerateListingResponse] = None
