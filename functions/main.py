from firebase_admin import initialize_app
initialize_app()

from agents.environmental_agent import score_zone
from agents.community_agent import process_community_report
from agents.verification_agent import create_evidence_packet
from sos.sos_handler import handle_sos_event

# firebase deploy --only functions will pick up all decorated functions above
