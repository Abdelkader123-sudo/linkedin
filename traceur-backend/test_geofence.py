import unittest

from geofence import evaluer_hors_zone


class GeofenceTests(unittest.TestCase):
    def test_point_exterieur_a_moins_de_dix_metres_est_hors_zone(self):
        sommets = [
            (36.8, 10.18),
            (36.8, 10.19),
            (36.81, 10.19),
            (36.81, 10.18),
        ]

        hors, distance_bord = evaluer_hors_zone(36.79995, 10.185, sommets)

        self.assertTrue(hors)
        self.assertLess(distance_bord, 10)


if __name__ == "__main__":
    unittest.main()
