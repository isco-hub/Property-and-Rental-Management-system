from django.test import TestCase
from apps.accounts.models import User
from .models import Property, Unit


def make_user(n=1):
    return User.objects.create_user(
        username=f'owner{n}', email=f'owner{n}@example.com',
        phone=f'+25670000{n:04d}', password='Pass123!', role='landlord',
    )


class PropertyModelTest(TestCase):
    def setUp(self):
        self.owner = make_user(1)
        self.prop = Property.objects.create(
            owner=self.owner,
            name='Sunset Apartments',
            address='Kampala, Uganda',
            property_type='apartment',
            total_units=10,
        )

    def test_str(self):
        self.assertEqual(str(self.prop), 'Sunset Apartments')

    def test_valid_property_types(self):
        valid = [t[0] for t in Property.PROPERTY_TYPES]
        self.assertIn('apartment', valid)
        self.assertIn('house', valid)
        self.assertIn('commercial', valid)
        self.assertIn('hostel', valid)

    def test_owner_relation(self):
        self.assertEqual(self.prop.owner, self.owner)

    def test_cascade_delete(self):
        prop_id = self.prop.id
        self.owner.delete()
        self.assertFalse(Property.objects.filter(id=prop_id).exists())


class UnitModelTest(TestCase):
    def setUp(self):
        self.owner = make_user(2)
        self.prop = Property.objects.create(
            owner=self.owner, name='Green Hostel',
            address='Entebbe Rd', property_type='hostel', total_units=5,
        )
        self.unit = Unit.objects.create(
            property=self.prop, unit_number='A1', rent_amount=350000,
        )

    def test_str(self):
        self.assertEqual(str(self.unit), 'Green Hostel - A1')

    def test_default_not_occupied(self):
        self.assertFalse(self.unit.is_occupied)

    def test_unit_belongs_to_property(self):
        self.assertIn(self.unit, self.prop.units.all())

    def test_cascade_delete_with_property(self):
        unit_id = self.unit.id
        self.prop.delete()
        self.assertFalse(Unit.objects.filter(id=unit_id).exists())
