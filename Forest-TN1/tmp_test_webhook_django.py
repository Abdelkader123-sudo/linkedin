import os
import django
import json
from django.test import RequestFactory

os.environ.setdefault('DJANGO_SETTINGS_MODULE', 'forest.settings')
django.setup()

from TTN.views import ttn_webhook

rf = RequestFactory()
payload = {
    "end_device_ids": {
        "device_id": "forestttn",
        "application_ids": {"application_id": "forest123"},
        "dev_eui": "70B3D57ED00788BB",
        "join_eui": "0000000000000000"
    },
    "uplink_message": {
        "f_port": 1,
        "frm_payload": "CloVfAP0AJY=",
        "decoded_payload": {
            "gas": 150,
            "humidity": 55,
            "pressure": 1012,
            "temperature": 26.5
        },
        "rx_metadata": [
            {
                "gateway_ids": {"gateway_id": "test"},
                "rssi": 42,
                "channel_rssi": 42,
                "snr": 4.2
            }
        ],
        "settings": {
            "data_rate": {
                "lora": {"bandwidth": 125000, "spreading_factor": 7}
            },
            "frequency": "868000000"
        }
    }
}
req = rf.post('/api/ttn/webhook/', data=json.dumps(payload), content_type='application/json', HTTP_AUTHORIZATION='Bearer test-secret')
resp = ttn_webhook(req)
print('status', resp.status_code)
print(resp.content.decode('utf-8'))
