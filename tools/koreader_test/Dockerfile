FROM ubuntu:latest
RUN apt-get update -qq && apt-get install -y -qq xvfb xdotool imagemagick x11-apps libsdl3-0 libsdl2-2.0-0 ca-certificates >/dev/null 2>&1 || (apt-get install -y -qq xvfb xdotool imagemagick libsdl2-2.0-0 ca-certificates >/dev/null)
COPY koreader.deb /tmp/
RUN apt-get install -y -qq /tmp/koreader.deb >/dev/null && ls /usr/lib/koreader | head -50
