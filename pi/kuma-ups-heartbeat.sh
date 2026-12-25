#!/bin/bash
# Ziel: /usr/local/bin/kuma-ups-heartbeat.sh auf dem Raspberry Pi
#
# Periodischer Heartbeat fuer den Uptime-Kuma-Push-Monitor der USV.
# Bewusst unter einem unprivilegierten User per Cron laufen lassen (nicht
# root) - braucht nur upsc (Leseabfrage) und curl (ausgehender Request),
# beides ohne erhoehte Rechte moeglich. Details: monitoring/SETUP.md.
#
# Crontab-Eintrag (als unprivilegierter User, NICHT root):
#   */2 * * * * /usr/local/bin/kuma-ups-heartbeat.sh

UPS="apc2200@localhost"
KUMA_URL="http://<kuma-ip>:3001/api/push/<token>"

# Bis zu 3 Versuche: ein kurzer Aussetzer (z.B. Neustart des Treibers) soll
# keinen Fehlalarm ausloesen.
STATUS=""
for attempt in 1 2 3; do
  STATUS=$(upsc "$UPS" ups.status 2>/dev/null) && break
  STATUS=""
  [ "$attempt" -lt 3 ] && sleep 5
done

# "up" nur bei bestaetigtem Netzbetrieb (OL). Ist die USV nicht abfragbar
# (Kabel, Treiber, upsd) oder der Status unbekannt, ist die Ueberwachung
# ausgefallen - das muss Kuma als "down" sehen, nicht als "OK".
case " $STATUS " in
  *" OB "*) curl -s "${KUMA_URL}?status=down&msg=USV+auf+Batterie&ping=" >/dev/null ;;
  *" OL "*) curl -s "${KUMA_URL}?status=up&msg=OK&ping=" >/dev/null ;;
  *)        curl -s "${KUMA_URL}?status=down&msg=USV-Status+nicht+abfragbar&ping=" >/dev/null ;;
esac
