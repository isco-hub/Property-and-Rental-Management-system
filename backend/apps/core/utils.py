from rest_framework.response import Response
from rest_framework import status
from typing import Any, Dict, Optional

class APIResponse:
    """Standardized API response format"""
    
    @staticmethod
    def success(data: Any = None, message: str = "Success", status_code: int = status.HTTP_200_OK) -> Response:
        return Response({
            "success": True,
            "message": message,
            "data": data
        }, status=status_code)
    
    @staticmethod
    def error(message: str = "Error", errors: Optional[Dict] = None, status_code: int = status.HTTP_400_BAD_REQUEST) -> Response:
        response_data = {
            "success": False,
            "message": message
        }
        if errors:
            response_data["errors"] = errors
        return Response(response_data, status=status_code)
    
    @staticmethod
    def created(data: Any = None, message: str = "Created successfully") -> Response:
        return APIResponse.success(data, message, status.HTTP_201_CREATED)
    
    @staticmethod
    def not_found(message: str = "Resource not found") -> Response:
        return APIResponse.error(message, status_code=status.HTTP_404_NOT_FOUND)
    
    @staticmethod
    def unauthorized(message: str = "Unauthorized") -> Response:
        return APIResponse.error(message, status_code=status.HTTP_401_UNAUTHORIZED)
    
    @staticmethod
    def forbidden(message: str = "Forbidden") -> Response:
        return APIResponse.error(message, status_code=status.HTTP_403_FORBIDDEN)