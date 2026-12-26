#!/usr/bin/env python3
"""Writes config/firebase.cfg (read by FirebaseClient) from a Firebase
google-services.json: the project id and the app's API key. The file is
ignored by git; run this again after downloading a new google-services.json.

  python3 tools/firebase_config.py build/android/chainescape/google-services.json
"""
import json
import sys


def main(path: str) -> None:
    data = json.load(open(path))
    project = data["project_info"]["project_id"]
    keys = []
    for client in data.get("client", []):
        for key in client.get("api_key", []):
            if key.get("current_key"):
                keys.append(key["current_key"])
    if not keys:
        sys.exit("no API key in " + path)
    with open("config/firebase.cfg", "w") as out:
        out.write("[firebase]\n\n")
        out.write('project_id="%s"\n' % project)
        out.write('api_key="%s"\n' % keys[0])
    print("wrote config/firebase.cfg for project", project)


if __name__ == "__main__":
    main(sys.argv[1] if len(sys.argv) > 1 else "build/android/chainescape/google-services.json")
