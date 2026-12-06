from rest_framework import serializers

from .models import User


class RegisterSerializer(serializers.ModelSerializer):
    password = serializers.CharField(write_only=True, min_length=6)

    class Meta:
        model = User
        fields = ["id", "username", "email", "password", "role"]

    def validate_role(self, value):
        request = self.context.get("request")
        if value == User.Roles.ADMIN:
            if not (request and request.user.is_authenticated and request.user.is_admin_role):
                raise serializers.ValidationError(
                    "Seul un administrateur existant peut créer un compte administrateur."
                )
        return value

    def create(self, validated_data):
        password = validated_data.pop("password")
        user = User(**validated_data)
        user.set_password(password)
        user.save()
        return user


class UserSerializer(serializers.ModelSerializer):
    is_admin = serializers.SerializerMethodField()

    class Meta:
        model = User
        fields = ["id", "username", "email", "role", "is_admin", "date_joined"]

    def get_is_admin(self, obj) -> bool:
        return obj.is_admin_role
