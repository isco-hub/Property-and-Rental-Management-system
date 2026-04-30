from rest_framework.throttling import AnonRateThrottle, UserRateThrottle


class RegisterThrottle(AnonRateThrottle):
    rate = '5/hour'


class LoginThrottle(AnonRateThrottle):
    rate = '10/hour'


class OTPThrottle(UserRateThrottle):
    """Covers VerifyPhoneView — limits OTP guesses per authenticated user."""
    rate = '5/hour'


class ResendVerificationThrottle(UserRateThrottle):
    rate = '3/hour'
