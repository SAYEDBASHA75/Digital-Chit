import sys
sys.path.insert(0, ".")
from api.main import app
print("FastAPI app OK")
from inference.kyc_quality_infer import predict_quality
print("KYC quality infer OK")
from inference.kyc_tampering_infer import predict_tampering
print("KYC tampering infer OK")
from inference.kyc_duplicate_infer import check_duplicate
print("KYC duplicate infer OK")
from inference.fraud_infer import predict_fraud
print("Fraud infer OK")
from inference.financial_safety_infer import predict_financial_safety
print("Financial safety infer OK")
print("\nAll modules loaded successfully.")
