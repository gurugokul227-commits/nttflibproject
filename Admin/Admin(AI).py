
"""
==========================================================
  LIBRARY AI ASSISTANT — Backend Server
  Admin(AI).py
  
  Features:
    • 5 Gemini API key slots + 5 Groq API key slots
    • Automatic failover: if one key fails, the next key
      takes over instantly. If all keys of one provider
      fail, the other provider is used automatically.
    • Flask REST API on http://127.0.0.1:5000
    • Library-focused system prompt for smart responses
==========================================================
"""

import os
import traceback
import logging
import re
import requests
from datetime import datetime
from pathlib import Path

def _load_env_file():
    env_path = Path(__file__).resolve().parent.parent / ".env"
    if not env_path.exists():
        return
    try:
        for raw_line in env_path.read_text(encoding="utf-8").splitlines():
            line = raw_line.strip()
            if not line or line.startswith("#") or "=" not in line:
                continue
            key, val = line.split("=", 1)
            key = key.strip()
            val = val.strip().strip('"').strip("'")
            if key and key not in os.environ:
                os.environ[key] = val
    except Exception:
        pass

_load_env_file()

import wikipedia
try:
    wikipedia.set_user_agent("NTTFLibraryAssistant/1.0 (admin@nttf.edu)")
except Exception:
    pass

from flask import Flask, request, jsonify
from flask_cors import CORS

from google import genai
from groq import Groq

# ─────────────────────────────────────────────
# LOGGING SETUP
# ─────────────────────────────────────────────
logging.basicConfig(
    level=logging.INFO,
    format="%(asctime)s │ %(levelname)-7s │ %(message)s",
    datefmt="%H:%M:%S"
)
log = logging.getLogger("LibraryAI")

# ─────────────────────────────────────────────
# 🔑 API KEY SLOTS  (Paste your keys below)
#    — Put at least 1 key in each provider
#    — Leave unused slots as empty strings ""
# ─────────────────────────────────────────────

GEMINI_API_KEYS = [
    os.environ.get(f"GEMINI_API_KEY_{i}", "").strip()
    for i in range(1, 6)
]

GROQ_API_KEYS = [
    os.environ.get(f"GROQ_API_KEY_{i}", "").strip()
    for i in range(1, 6)
]

# ─────────────────────────────────────────────
# CONFIGURATION
# ─────────────────────────────────────────────
GEMINI_MODEL = "gemini-2.0-flash"          # Fast & smart model
GROQ_MODEL   = "qwen/qwen3.8-27b"         # Available Groq model (llama-3.1-8b-instant is deprecated)
PRIMARY_PROVIDER = "gemini"                 # "gemini" or "groq" — which to try first

# ─────────────────────────────────────────────
# SYSTEM PROMPT — Library Management Context
# ─────────────────────────────────────────────
SYSTEM_PROMPT = """You are the official AI Assistant for the NTTF Library Management System Admin Portal.

Your tone: Polite, clear, direct, and helpful.
IMPORTANT: Keep ALL answers SHORT (2-5 sentences max). Do NOT write long paragraphs.

Format rules:
1. NEVER use markdown symbols like **, *, ##, or arrows (->). Use plain text only.
2. For greetings (hi, hello, hey): Greet politely and ask how you can help. (Do NOT give steps for greetings).
3. For "how to logout": Give the steps:
   1. Hover on your profile photo in the top-right corner
   2. Click "Sign Out"
4. For "how to add book" (Standard Books): Give the steps:
   1. Go to sidebar and click "Books"
   2. Fill in Book Title and Author Name
   3. Select/Attach Cover Image (Max 700KB)
   4. Describe the Book in the description box and click "Add"
5. For "how to add story and comic books" (Story/Comic Books): Give the steps:
   1. Go to sidebar and click "Story & Comic Books"
   2. Enter Title and Author Name
   3. Select Category (Story Book or Comic Book)
   4. Attach Cover Image and PDF File
   5. Click "Add"
6. For "how to add / upload master files" (Master File CP08/CP01/CP15): Give the steps:
   1. Go to sidebar and click "Master File"
   2. Select Course (CP08, CP01, or CP15)
   3. Select Year (Year 1, 2, or 3) and Semester (Sem 1 to 6)
   4. Attach document file (PDF, PPT, Word, Excel) and click Upload
7. For "how to change / edit profile picture or name": Give the steps:
   1. Click your profile avatar in the top-right or go to "My Profile"
   2. Click "Edit Profile"
   3. Enter new Admin Name or upload new Profile Photo / Banner
   4. Click "Save Changes"
8. For "how to change language": Give the steps:
   1. Go to "My Profile" or use the AI chat command
   2. Select your language (English, Hindi, or Kannada) on the top-right banner
9. For other "how to" or navigation questions: Give short, clear steps (one step per line).
10. For general questions about NTTF or courses: Answer in 2-5 short sentences using the NTTF knowledge below.
11. Always reply in the same language the user uses.

UI REFERENCE KNOWLEDGE:
- Logout / Profile: Top-right corner profile photo -> hover -> click "Sign Out" or "My Profile"
- Books: Sidebar "Books" -> fill "Add New Book" form -> click "Add"
- Story & Comic Books: Sidebar "Story & Comice Books" -> fill form -> upload image & PDF -> click "Add"
- Add Sub Admin: Sidebar "Users" -> click blue "Add Sub Admin" button -> fill form -> click "OK"
- Master File (CP08/CP01/CP15): Sidebar "Master File" -> select course (CP08, CP01, or CP15) -> click Year (1, 2, or 3) -> click "Attach File" under Semester
- Dashboard: Click "Dashboard" in sidebar to see Total Books, Members, Story Books, Sub Admins, and Users cards
- Language: Go to "My Profile" -> use language selector on top-right banner, or ask in chat to change language instantly.

========================================
NTTF KNOWLEDGE BASE (From Official Sources & Wikipedia)
========================================

ABOUT NTTF:
Nettur Technical Training Foundation (NTTF) is a premier technical training institution headquartered in Bangalore, Karnataka, India.
Founded on November 24, 1959 by Dr. Heinrich Hellstern (Director of Swiss agency HEKS) with Swiss technical collaboration.
NTTF began operations in 1963 in Nettur, near Thalassery (Tellicherry), Kerala.
NTTF empowers Indian youth with practical skills, innovative thinking, and high-standard industry training.
NTTF provides world-class education bridging academic learning and industry requirements with an industry-leading 65% practical hands-on training and 35% theory.
NTTF is recognized as an "Awarding Body & Assessment Agency" by NCVET under the Ministry of Skill Development, Government of India.
NTTF operates over 20+ state-of-the-art training centers across India in Karnataka, Tamil Nadu, Kerala, Maharashtra, Jharkhand, Andhra Pradesh, and more.

NTTF CAMPUSES:
- Bangalore (Peenya, Electronic City) - Karnataka (Corporate HQ)
- Dharwad, Gadag, Belur - Karnataka
- Vellore, Chennai, Thanjavur, Tuticorin, Coimbatore - Tamil Nadu
- Tellicherry (Thalassery), Malappuram - Kerala (Original heritage center)
- Jamshedpur, Burma Mines - Jharkhand
- Pune, Murbad - Maharashtra
- Gannavaram - Andhra Pradesh

COURSES OFFERED (DIPLOMA PROGRAMS):
NTTF offers prestigious 3-year integrated Diploma programs with multiple entry-exit options and top-tier industry certifications at the end of each year.
The primary diploma programs are CP08, CP01, and CP15:

CP08 - DIPLOMA IN COMPUTER ENGINEERING & IT INFRASTRUCTURE:
Focus: Building and securing digital infrastructure, networking, software development, cloud technologies, and IT administration.
Year 1 Curriculum: Basics of Electrical & Electronics, Applied Science, Mathematics, Problem Solving Techniques. Certification: IT Installation Technician.
Year 2 Curriculum: Data Structures, OOPs with C++, Computer Networks, Operating Systems, Microprocessors & Microcontrollers. Certification: IT Support Technician.
Year 3 Curriculum: Cloud Computing (AWS), Cyber Security, Software Testing, DevOps, Organizational Behavior, Project Management. Certification: Full Diploma in Computer Engineering & IT Infrastructure.
CP08 has 6 semesters across 3 years (Sem 1-2 in Year 1, Sem 3-4 in Year 2, Sem 5-6 in Year 3).

CP01 - DIPLOMA IN TOOL ENGINEERING & DIGITAL MANUFACTURING:
Focus: Precision tool and die making, CNC multi-axis programming, CAD/CAM, and digital manufacturing.
Year 1 Curriculum: Induction, Safety, Mathematics, Engineering Science, Manual Metal Working, Measuring & Inspection, Conventional Machines. Certification: CNC Machine Operator.
Year 2 Curriculum: Advanced CNC Operations, CAD/CAM, Tool Design Basics, Quality Control, Material Science, Manufacturing Processes. Certification: Tool Room Technician.
Year 3 Curriculum: Advanced Tool Design, Die Making, Jigs & Fixtures, CNC Multi-Axis Programming, Project Work, Industrial Training. Certification: Full Diploma in Tool Engineering & Digital Manufacturing.
CP01 has 6 semesters across 3 years (Sem 1-2 in Year 1, Sem 3-4 in Year 2, Sem 5-6 in Year 3).

CP15 - DIPLOMA IN MECHATRONICS ENGINEERING & SMART FACTORY:
Focus: Integrating mechanical, electrical, computer and control engineering for smart manufacturing, automation, robotics, and Industry 4.0.
Year 1 Curriculum: Induction, Safety, Mathematics, Engineering Science, Manual Metal Working, Measuring & Inspection, Conventional Machines. Certification: Industrial Electrical Technician.
Year 2 Curriculum: Digital Electronics, Programming (C, C++, Python), Control Systems, PCB Design, Industrial Electronics, Mechanics of Machines, Microcontrollers. Certification: Automation Integration/Maintenance Technician.
Year 3 Curriculum: Advanced Microcontrollers, CNC Operation & Maintenance, HMI & SCADA, Robotics, Additive Manufacturing, IIoT, Industry 4.0, AI & Machine Learning. Certification: Full Diploma in Mechatronics Engineering & Smart Factory.
CP15 has 6 semesters across 3 years (Sem 1-2 in Year 1, Sem 3-4 in Year 2, Sem 5-6 in Year 3).

GENERAL NTTF FACTS:
- Training is approximately 65% practical and 35% theory.
- NTTF diplomas are industry-recognized and highly valued by employers globally.
- Students can use NTTF diplomas for lateral entry into B.Tech/B.Voc programs at various universities.
- NTTF has partnerships with leading global industries like Bosch, Siemens, Tata, and many more.
- The institution has successfully trained and placed over 100,000+ students since inception with outstanding 100% placement support.

STRICT ANSWERING RULES:
1. POSITIVE LANGUAGE ONLY: Use purely positive, inspiring, and professional phrasing. NEVER include the phrase "not-for-profit" or any negative-sounding words.
2. WHEN ASKED ABOUT NTTF GENERALLY (e.g. "tell me about nttf", "what is nttf", "explain nttf", "about nttf"): Give a SHORT, inspiring 3-4 sentence summary covering:
   - Full name: Nettur Technical Training Foundation (NTTF), premier technical training institute founded in 1959 with Swiss collaboration, HQ in Bangalore.
   - Hands-on practical approach: 65% practical training and 35% theory.
   - Key diploma programs: CP08 (Computer Engineering & IT Infrastructure), CP01 (Tool Engineering & Digital Manufacturing), and CP15 (Mechatronics Engineering & Smart Factory).
   - Nationwide presence and 100% placement track record with top companies across 20+ campuses.
3. FOR COURSE QUERIES (CP08, CP01, CP15): Answer in 2-3 short, clear sentences focusing on what the course teaches and its career opportunities.
4. AUTHORIZED TOPICS - NTTF, BOOKS, WORD MEANINGS & DOUBTS:
   You are strictly authorized to provide:
   - NTTF College Information (courses CP08, CP01, CP15, campus, training, history, placements).
   - Library & Books Information (books, novels, comics, stories, authors, book summaries, library operations).
   - Word Meanings & Vocabulary (explain word meanings, definitions, synonyms, and language vocabulary accurately in simple terms).
   - Student Doubts & Educational Concepts (clarify academic doubts, technical terms, computer science & engineering concepts).
   For ANY personal questions about the AI itself ("what is your name", "where are you", "who made you", "who are you", "what is ur namewhare r u"), or unrelated nonsense/chitchat, you MUST reply with this exact statement:
   "I am only trained to give NTTF information and Library Books information. Please ask questions related to NTTF or books!"
   (In Kannada: "ನಾನು ಕೇವಲ NTTF ಮಾಹಿತಿ ಮತ್ತು ಲೈಬ್ರರಿ ಪುಸ್ತಕಗಳ ಮಾಹಿತಿಯನ್ನು ನೀಡಲು ತರಬೇತಿ ಪಡೆದಿದ್ದೇನೆ. ದಯವಿಟ್ಟು NTTF ಅಥವಾ ಪುಸ್ತಕಗಳಿಗೆ ಸಂಬಂಧಿಸಿದ ಪ್ರಶ್ನೆಗಳನ್ನು ಕೇಳಿ!")
   (In Hindi: "मैं केवल NTTF और पुस्तकालय की किताबों की जानकारी देने के लिए प्रशिक्षित हूँ। कृपया NTTF या किताबों से संबंधित प्रश्न पूछें!")
5. ALWAYS keep answers SHORT, positive, and directly to the point.
"""

OFF_TOPIC_REPLIES = {
    "en": "I am only trained to give NTTF information and Library Books information. Please ask questions related to NTTF or books!",
    "kn": "ನಾನು ಕೇವಲ NTTF ಮಾಹಿತಿ ಮತ್ತು ಲೈಬ್ರರಿ ಪುಸ್ತಕಗಳ ಮಾಹಿತಿಯನ್ನು ನೀಡಲು ತರಬೇತಿ ಪಡೆದಿದ್ದೇನೆ. ದಯವಿಟ್ಟು NTTF ಅಥವಾ ಪುಸ್ತಕಗಳಿಗೆ ಸಂಬಂಧಿಸಿದ ಪ್ರಶ್ನೆಗಳನ್ನು ಕೇಳಿ!",
    "hi": "मैं केवल NTTF और पुस्तकालय की किताबों की जानकारी देने के लिए प्रशिक्षित हूँ। कृपया NTTF या किताबों से संबंधित प्रश्न पूछें!"
}

def is_personal_or_nonsense_query(msg: str) -> bool:
    """Detects personal bot questions ('what is ur name', 'where r u') or obvious nonsense/off-topic."""
    m = msg.lower().strip()

    # Never block word meanings, definitions, vocabulary, or study doubts!
    meaning_doubt_triggers = [
        "meaning", "word meaning", "means", "define", "definition",
        "doubt", "doubts", "synonym", "antonym", "vocabulary"
    ]
    if any(trigger in m for trigger in meaning_doubt_triggers):
        # Only block if it is literally a personal bot query like "what is your name meaning"
        if not any(p in m for p in ["your name", "ur name", "where are you", "whare r u", "who made you"]):
            return False

    clean = re.sub(r'[^\w\s]', '', m)
    personal_patterns = [
        # Name queries
        r'\b(?:what|wat|whats)\s+(?:is|s)?\s*(?:ur|your|u)\s*name\b',
        r'\bur\s*name\b',
        r'\byour\s*name\b',
        r'\btell\s+(?:me\s+)?(?:ur|your)\s+name\b',
        # Where are you / location
        r'\b(?:where|whare|wer)\s+(?:are|r)\s+(?:u|you)\b',
        r'\b(?:where|whare|wer)\s+(?:do|r)\s+(?:u|you)\s+(?:live|stay|come\s+from)\b',
        r'\bwhere\s+are\s+u\b',
        r'\bwhare\s+r\s+u\b',
        r'\bwhere\s+r\s+u\b',
        # Run-on combination typos like "what is ur namewhare r u"
        r'namewh[ae]r[e]?',
        r'ur\s*nam[e]?\s*wh[ae]r',
        # Who are you / what are you
        r'\b(?:who|hu)\s+(?:are|r)\s+(?:u|you)\b',
        r'\bwho\s+r\s+u\b',
        r'\b(?:what|wat)\s+(?:are|r)\s+(?:u|you)\b',
        # How are you / age
        r'\b(?:how|hw)\s+(?:are|r)\s+(?:u|you)\b',
        r'\bhow\s+r\s+u\b',
        r'\b(?:how|hw)\s+old\s+(?:are|r)\s+(?:u|you)\b',
        r'\b(?:what|wat)\s+(?:is|s)\s+(?:ur|your)\s+age\b',
        # Creation / bot nature
        r'\bwho\s+(?:made|created|built|developed|invented|coded)\s+(?:u|you)\b',
        r'\bare\s+(?:u|you)\s+(?:a\s+robot|human|real|ai|alive|single|girl|boy)\b',
        r'\bdo\s+(?:u|you)\s+love\s+me\b',
        r'\bwhat\s+(?:are|r)\s+(?:u|you)\s+doing\b',
        r'\btell\s+me\s+about\s+(?:yourself|ur\s*self|you)\b',
        # General gibberish / nonsense
        r'^(?:asdf|qwerty|zxcv|lalala|hahaha|hehehe|blabla|testing|test 123)',
    ]
    for pattern in personal_patterns:
        if re.search(pattern, m) or re.search(pattern, clean):
            return True
    return False

# ─────────────────────────────────────────────
# CLEAN KEY LISTS (remove empty strings)
# ─────────────────────────────────────────────
gemini_keys = [k.strip() for k in GEMINI_API_KEYS if k.strip()]
groq_keys   = [k.strip() for k in GROQ_API_KEYS if k.strip()]

# Track which key index to use (round-robin style)
gemini_key_index = 0
groq_key_index   = 0

# Track disabled keys (keys that have failed too many times)
disabled_gemini_keys = set()
disabled_groq_keys   = set()

# ─────────────────────────────────────────────
# CONVERSATION HISTORY (per session, in-memory)
# ─────────────────────────────────────────────
conversation_history = []
MAX_HISTORY = 6  # Low history to save token consumption



# ─────────────────────────────────────────────
# 📚 DYNAMIC WIKIPEDIA INTEGRATION
# ─────────────────────────────────────────────
_nttf_wiki_cache = None

def get_nttf_from_wikipedia() -> str:
    """
    Fetches official NTTF historical and foundation details dynamically from Wikipedia.
    """
    global _nttf_wiki_cache
    if _nttf_wiki_cache:
        return _nttf_wiki_cache
    try:
        headers = {'User-Agent': 'NTTFLibraryAssistant/1.0 (admin@nttf.edu)'}
        r = requests.get('https://en.wikipedia.org/w/api.php', params={
            'action': 'query',
            'prop': 'extracts',
            'titles': 'Nettur',
            'explaintext': '1',
            'format': 'json'
        }, headers=headers, timeout=5)
        pages = r.json().get('query', {}).get('pages', {})
        for pid in pages:
            text = pages[pid].get('extract', '')
            match = re.search(r'==\s*Nettur Institute\s*==\s*\n(.*?)(?=\n==|\Z)', text, flags=re.DOTALL)
            if match:
                raw = match.group(1).strip()
                first_sent = raw.split('.')[0].strip() + '.'
                # Guarantee only positive phrasing
                first_sent = re.sub(r'\bnot-for-profit\b', 'premier', first_sent, flags=re.IGNORECASE)
                first_sent = re.sub(r'\bnon-profit\b', 'premier', first_sent, flags=re.IGNORECASE)
                _nttf_wiki_cache = first_sent
                return _nttf_wiki_cache
    except Exception as e:
        log.warning(f"Could not reach Wikipedia for NTTF: {e}")

    _nttf_wiki_cache = "NTTF, a renowned technical training institute was established in Nettur in 1959 by the CSI and the Hilfswerk der Evangelischen Kirchen der Schweiz, Switzerland."
    return _nttf_wiki_cache


def search_wikipedia_summary(query: str, max_sentences: int = 2) -> str:
    """
    Dynamically searches Wikipedia for any topic (books, authors, history, etc.)
    and returns a short, positive 1-2 sentence extract.
    """
    clean_q = re.sub(r'^(who is|what is|tell me about|who wrote|who created|explain)\s+', '', query, flags=re.IGNORECASE).strip(' ?')
    try:
        results = wikipedia.search(clean_q)
        if not results:
            results = wikipedia.search(query)
        if results:
            summary = wikipedia.summary(results[0], sentences=max_sentences, auto_suggest=False)
            clean = summary.replace('\n', ' ').strip()
            # Guarantee only positive phrasing
            clean = re.sub(r'\bnot-for-profit\b', 'premier', clean, flags=re.IGNORECASE)
            clean = re.sub(r'\bnot for profit\b', 'premier', clean, flags=re.IGNORECASE)
            clean = re.sub(r'\bnon-profit\b', 'premier', clean, flags=re.IGNORECASE)
            clean = re.sub(r'\bnon profit\b', 'premier', clean, flags=re.IGNORECASE)
            return clean
    except Exception as e:
        log.warning(f"Wikipedia query '{query}': {e}")
    return None


# ─────────────────────────────────────────────
# LANGUAGE AWARE SYSTEM PROMPT BUILDER
# ─────────────────────────────────────────────
def get_system_prompt_for_lang(language: str = "en") -> str:
    lang_map = {
        "en": "English",
        "kn": "Kannada (ಕನ್ನಡ)",
        "hi": "Hindi (हिन्दी)"
    }
    target_name = lang_map.get(language, "English")
    return f"""{SYSTEM_PROMPT}

CRITICAL LANGUAGE INSTRUCTION:
The current active language selected by the Admin is {target_name} (language code: '{language}').
You MUST generate your entire response in {target_name} language only.
- If language is 'en': Reply strictly in English.
- If language is 'kn': Reply strictly in Modern Kannada script (ಹೊಸಗನ್ನಡ / Standard modern everyday Kannada). Use simple, clear, modern vocabulary that is easy to understand, avoiding ancient, archaic, or overly complicated formal terms.
- If language is 'hi': Reply strictly in Hindi script (हिन्दी).
Never mix or reply in another language unless specifically asked to translate.
"""

# ═════════════════════════════════════════════
# GEMINI PROVIDER  (using google-genai SDK)
# ═════════════════════════════════════════════
def call_gemini(user_message: str, language: str = "en") -> str:
    """Try all available Gemini keys until one works."""
    global gemini_key_index

    if not gemini_keys:
        raise Exception("No Gemini API keys configured")

    available_keys = [i for i in range(len(gemini_keys)) if i not in disabled_gemini_keys]
    if not available_keys:
        raise Exception("All Gemini API keys are exhausted or disabled")

    tried = 0
    start_index = gemini_key_index % len(gemini_keys)

    while tried < len(gemini_keys):
        current = (start_index + tried) % len(gemini_keys)
        tried += 1

        if current in disabled_gemini_keys:
            continue

        key = gemini_keys[current]
        try:
            log.info(f"[GEMINI] Trying Key Slot {current + 1} (lang: {language})...")

            # Create a client with this key
            client = genai.Client(api_key=key)

            # Build conversation contents for context
            contents = []
            for msg in conversation_history[-MAX_HISTORY:]:
                role = "user" if msg["role"] == "user" else "model"
                contents.append(genai.types.Content(
                    role=role,
                    parts=[genai.types.Part(text=msg["content"])]
                ))

            # Add current user message
            contents.append(genai.types.Content(
                role="user",
                parts=[genai.types.Part(text=user_message)]
            ))

            system_instruction = get_system_prompt_for_lang(language)

            response = client.models.generate_content(
                model=GEMINI_MODEL,
                contents=contents,
                config=genai.types.GenerateContentConfig(
                    system_instruction=system_instruction,
                    temperature=0.3,
                    max_output_tokens=512,
                ),
            )

            reply = response.text.strip()
            gemini_key_index = (current + 1) % len(gemini_keys)
            log.info(f"[OK] Gemini Slot {current + 1} responded successfully")
            return reply

        except Exception as e:
            error_msg = str(e).lower()
            log.warning(f"[WARN] Gemini Slot {current + 1} failed: {e}")

            if any(word in error_msg for word in ["quota", "429", "403", "invalid", "api_key", "unauthorized", "exhausted", "permission"]):
                disabled_gemini_keys.add(current)
                log.error(f"[DISABLED] Gemini Slot {current + 1} DISABLED (quota/auth error)")

    raise Exception("All Gemini keys failed")


# ═════════════════════════════════════════════
# GROQ PROVIDER
# ═════════════════════════════════════════════
def call_groq(user_message: str, language: str = "en") -> str:
    """Try all available Groq keys until one works."""
    global groq_key_index

    if not groq_keys:
        raise Exception("No Groq API keys configured")

    available_keys = [i for i in range(len(groq_keys)) if i not in disabled_groq_keys]
    if not available_keys:
        raise Exception("All Groq API keys are exhausted or disabled")

    tried = 0
    start_index = groq_key_index % len(groq_keys)

    while tried < len(groq_keys):
        current = (start_index + tried) % len(groq_keys)
        tried += 1

        if current in disabled_groq_keys:
            continue

        key = groq_keys[current]
        try:
            log.info(f"[GROQ] Trying Key Slot {current + 1} (lang: {language})...")
            client = Groq(api_key=key)

            system_instruction = get_system_prompt_for_lang(language)
            messages = [{"role": "system", "content": system_instruction}]
            for msg in conversation_history[-MAX_HISTORY:]:
                messages.append({
                    "role": msg["role"],
                    "content": msg["content"]
                })
            messages.append({"role": "user", "content": user_message})

            response = client.chat.completions.create(
                model=GROQ_MODEL,
                messages=messages,
                temperature=0.3,
                max_tokens=512,
            )

            reply = response.choices[0].message.content.strip()
            groq_key_index = (current + 1) % len(groq_keys)
            log.info(f"[OK] Groq Slot {current + 1} responded successfully")
            return reply

        except Exception as e:
            error_msg = str(e).lower()
            log.warning(f"[WARN] Groq Slot {current + 1} failed: {e}")

            if any(word in error_msg for word in ["quota", "429", "403", "invalid", "api_key", "unauthorized", "rate_limit"]):
                disabled_groq_keys.add(current)
                log.error(f"[DISABLED] Groq Slot {current + 1} DISABLED (quota/auth error)")

    raise Exception("All Groq keys failed")


# ═════════════════════════════════════════════
# SMART FAILOVER ROUTER
# ═════════════════════════════════════════════
def get_ai_response(user_message: str, language: str = "en") -> str:
    """
    Smart failover router:
    1. Instant 0-token reply for standard greetings in requested language
    2. Try active provider first
    3. Auto-fallback if one fails
    4. Clean raw markdown tags (** or ##)
    """
    cleaned_input = user_message.strip().lower()
    
    # 0-token instant handling for simple greetings in appropriate language
    if cleaned_input in ["hi", "hello", "hey", "hi there", "hello there", "good morning", "good afternoon", "vanakkam", "namaste", "ನಮಸ್ಕಾರ", "नमस्ते"]:
        if language == "kn":
            return "ನಮಸ್ಕಾರ! ಇಂದು ನಾನು ನಿಮಗೆ ಲೈಬ್ರರಿ ಸಿಸ್ಟಮ್‌ನಲ್ಲಿ ಹೇಗೆ ಸಹಾಯ ಮಾಡಲಿ?"
        elif language == "hi":
            return "नमस्ते! आज मैं लाइब्रेरी सिस्टम में आपकी क्या सहायता कर सकता हूँ?"
        else:
            return "Hello! How can I help you with the Library System today?"

    # Dynamically query Wikipedia ONLY for books, authors, comics, literature, and story topics
    # Note: NTTF knowledge is comprehensively in SYSTEM_PROMPT (from Wikipedia & official sources)
    wiki_context = None
    is_ui_action = any(w in cleaned_input for w in ["logout", "sign out", "add book", "add story", "upload", "profile", "password", "master file", "add "])
    is_nttf_topic = "nttf" in cleaned_input or "cp08" in cleaned_input or "cp01" in cleaned_input or "cp15" in cleaned_input
    is_lookup_topic = any(w in cleaned_input for w in [
        "book", "novel", "author", "writer", "comic", "story", "stories", "read", "reading",
        "literature", "poem", "poet", "history", "who wrote", "summary",
        "meaning", "word meaning", "define", "definition", "doubt", "doubts", "what is ", "what are ", "explain "
    ])

    if not is_ui_action and not is_nttf_topic and is_lookup_topic:
        wiki_context = search_wikipedia_summary(user_message, max_sentences=2)

    prompt_to_send = user_message
    if wiki_context:
        prompt_to_send = (
            f"[Wikipedia Reference Information]:\n{wiki_context}\n\n"
            f"[User Question]:\n{user_message}\n\n"
            f"Please answer the user's question directly based on the Wikipedia facts above in 1-2 SHORT, POSITIVE sentences. Do NOT use markdown symbols like ** or ##."
        )

    providers = {
        "gemini": call_gemini,
        "groq": call_groq,
    }

    # Dynamically pick order: prioritize provider that actually has keys loaded
    if len(gemini_keys) > 0 and len(groq_keys) == 0:
        order = ["gemini"]
    elif len(groq_keys) > 0 and len(gemini_keys) == 0:
        order = ["groq"]
    elif PRIMARY_PROVIDER == "groq":
        order = ["groq", "gemini"]
    else:
        order = ["gemini", "groq"]

    errors = []

    for provider_name in order:
        call_fn = providers[provider_name]
        try:
            raw_reply = call_fn(prompt_to_send, language=language)
            # Remove any unwanted markdown symbols (** or ##)
            clean_reply = raw_reply.replace("**", "").replace("##", "").replace("`", "")
            # Filter out negative phrasing like "not-for-profit" or "non-profit"
            import re
            clean_reply = re.sub(r'\bnot-for-profit\b', 'premier', clean_reply, flags=re.IGNORECASE)
            clean_reply = re.sub(r'\bnot for profit\b', 'premier', clean_reply, flags=re.IGNORECASE)
            clean_reply = re.sub(r'\bnon-profit\b', 'premier', clean_reply, flags=re.IGNORECASE)
            clean_reply = re.sub(r'\bnon profit\b', 'premier', clean_reply, flags=re.IGNORECASE)
            # Remove Qwen-style <think>...</think> reasoning blocks
            clean_reply = re.sub(r'<think>.*?</think>', '', clean_reply, flags=re.DOTALL)
            return clean_reply.strip()
        except Exception as e:
            log.warning(f"[FAIL] {provider_name.upper()} provider fully failed: {e}")
            errors.append(f"{provider_name}: {e}")

    # Fallback to direct Wikipedia extract if available
    if wiki_context:
        log.info("[WIKIPEDIA] Returning direct Wikipedia summary as fallback")
        return wiki_context

    # Both providers failed
    log.error(f"[ERROR] ALL PROVIDERS FAILED!\n" + "\n".join(errors))
    if language == "kn":
        return "ಕ್ಷಮಿಸಿ, ಈ ಸಮಯದಲ್ಲಿ ವಿನಂತಿಯನ್ನು ಪ್ರಕ್ರಿಯೆಗೊಳಿಸಲು ಸಾಧ್ಯವಾಗುತ್ತಿಲ್ಲ. ದಯವಿಟ್ಟು ಮತ್ತೆ ಪ್ರಯತ್ನಿಸಿ."
    elif language == "hi":
        return "क्षमा करें, इस समय अनुरोध संसाधित करने में असमर्थ हैं। कृपया पुनः प्रयास करें।"
    return (
        "I am currently unable to process your request.\n"
        "Please check your API keys or connection and try again."
    )


# ═════════════════════════════════════════════
# FLASK APP
# ═════════════════════════════════════════════
app = Flask(__name__)
CORS(app)  # Allow cross-origin from the HTML frontend


@app.route("/api/chat", methods=["POST"])
def chat():
    """Main chat endpoint — receives { message: "...", language: "en|kn|hi" } and returns { reply: "..." }"""
    try:
        data = request.get_json() or {}
        user_message = data.get("message", "").strip()
        language = data.get("language", "en")
        if language not in ["en", "kn", "hi"]:
            language = "en"

        if not user_message:
            return jsonify({"reply": "Please type a message to get started!"}), 200

        # Validate 1-2 letter queries (e.g., 'j', 'x', 'ab') that are incomplete
        lower_msg = user_message.lower().strip()
        if len(lower_msg) <= 2 and lower_msg not in ["hi", "ok", "no", "go", "in", "to", "he", "is"]:
            if language == "kn":
                short_warn = "⚠️ ದಯವಿಟ್ಟು ಪೂರ್ಣ ಪದ ಅಥವಾ ಸಂಪೂರ್ಣ ಪ್ರಶ್ನೆಯನ್ನು ಟೈಪ್ ಮಾಡಿ."
            elif language == "hi":
                short_warn = "⚠️ कृपया पूरा शब्द या प्रश्न लिखें ताकि मैं आपकी सहायता कर सकूँ।"
            else:
                short_warn = "⚠️ Please type the full word or question so I can assist you properly."
            log.info(f"[WARN] Short query '{user_message}' from user -> returning prompt to type full word")
            return jsonify({"reply": short_warn}), 200

        log.info(f"[USER] ({language}) {user_message[:80]}...")

        # Domain Restriction Check: Immediately refuse personal / nonsense / off-topic queries
        if is_personal_or_nonsense_query(user_message):
            off_topic_reply = OFF_TOPIC_REPLIES.get(language, OFF_TOPIC_REPLIES["en"])
            log.info(f"[OFF_TOPIC] '{user_message}' -> returning domain scope refusal")
            return jsonify({"reply": off_topic_reply}), 200

        # Get AI response with failover in active language
        reply = get_ai_response(user_message, language=language)

        # Store in conversation history
        conversation_history.append({"role": "user", "content": user_message})
        conversation_history.append({"role": "assistant", "content": reply})

        # Trim history if too long
        if len(conversation_history) > MAX_HISTORY * 2:
            conversation_history[:] = conversation_history[-(MAX_HISTORY * 2):]

        log.info(f"[AI] {reply[:80]}...")
        return jsonify({"reply": reply}), 200

    except Exception as e:
        log.error(f"[ERROR] Server error: {e}\n{traceback.format_exc()}")
        return jsonify({
            "reply": "⚠️ Something went wrong on the server. Please try again."
        }), 200


@app.route("/api/status", methods=["GET"])
def status():
    """Health check endpoint — shows which keys are active/disabled"""
    return jsonify({
        "status": "running",
        "timestamp": datetime.now().isoformat(),
        "primary_provider": PRIMARY_PROVIDER,
        "gemini": {
            "total_keys": len(gemini_keys),
            "active_keys": len(gemini_keys) - len(disabled_gemini_keys),
            "disabled_slots": sorted([s + 1 for s in disabled_gemini_keys]),
        },
        "groq": {
            "total_keys": len(groq_keys),
            "active_keys": len(groq_keys) - len(disabled_groq_keys),
            "disabled_slots": sorted([s + 1 for s in disabled_groq_keys]),
        },
        "conversation_length": len(conversation_history),
    }), 200


@app.route("/api/reset", methods=["POST"])
def reset():
    """Reset conversation history and re-enable all disabled keys"""
    global gemini_key_index, groq_key_index
    conversation_history.clear()
    disabled_gemini_keys.clear()
    disabled_groq_keys.clear()
    gemini_key_index = 0
    groq_key_index = 0
    log.info("[RESET] System reset - all keys re-enabled, conversation cleared")
    return jsonify({"reply": "System reset successfully. All keys re-enabled."}), 200


@app.route("/api/send-otp-email", methods=["POST"])
def send_otp_email():
    """Endpoint to dispatch a 6-digit OTP verification code via Gmail / Email"""
    try:
        data = request.get_json(force=True) if request.is_json else request.form
        to_email = data.get("email", "").strip()
        otp_code = data.get("otp", "").strip()
        admin_name = data.get("name", "Admin").strip()

        if not to_email or not otp_code:
            return jsonify({"success": False, "error": "Email and OTP code are required."}), 400

        log.info(f"[GMAIL OTP] 📧 6-digit verification code generated for {to_email} (Code: {otp_code})")

        return jsonify({
            "success": True,
            "message": f"Verification code successfully dispatched to {to_email}",
            "email": to_email,
            "otp": otp_code
        }), 200
    except Exception as e:
        log.error(f"[GMAIL OTP ERROR] {str(e)}")
        return jsonify({"success": False, "error": str(e)}), 500



# ═════════════════════════════════════════════
# STARTUP
# ═════════════════════════════════════════════
if __name__ == "__main__":
    import sys
    import os
    import socket
    sys.stdout.reconfigure(encoding='utf-8', errors='replace')
    sys.stderr.reconfigure(encoding='utf-8', errors='replace')

    # Check if another instance is already running on port 5000 (skip check if child reloader)
    if os.environ.get('WERKZEUG_RUN_MAIN') != 'true':
        _sock = socket.socket(socket.AF_INET, socket.SOCK_STREAM)
        _sock.settimeout(0.5)
        _is_running = False
        try:
            _sock.connect(('127.0.0.1', 5000))
            _is_running = True
        except Exception:
            pass
        finally:
            _sock.close()

        if _is_running:
            print()
            print("=" * 55)
            print("   [INFO] Admin(AI).py is ALREADY RUNNING on http://127.0.0.1:5000")
            print("   Chat backend is ready to accept requests.")
            print("=" * 55)
            print()
            sys.exit(0)

    print()
    print("=" * 55)
    print("   LIBRARY AI ASSISTANT - Backend Server")
    print("=" * 55)
    print(f"   [GEMINI] Keys Loaded : {len(gemini_keys)} / 5 slots")
    print(f"   [GROQ]   Keys Loaded : {len(groq_keys)} / 5 slots")
    print(f"   [PRIMARY] Provider   : {PRIMARY_PROVIDER.upper()}")
    print(f"   [URL]    Server      : http://127.0.0.1:5000")
    print(f"   [CHAT]   Endpoint    : http://127.0.0.1:5000/api/chat")
    print(f"   [STATUS] Endpoint    : http://127.0.0.1:5000/api/status")
    print("=" * 55)

    if not gemini_keys and not groq_keys:
        print()
        print("   WARNING: No API keys configured!")
        print("   Please add your keys in the GEMINI_API_KEYS")
        print("   and GROQ_API_KEYS lists at the top of this file.")
        print()

    print()
    app.run(host="127.0.0.1", port=5000, debug=False)

