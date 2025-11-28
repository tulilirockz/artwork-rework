FROM alpine:latest
RUN apk add bash jq yq imagemagick
COPY ./scripts/* /usr/libexec/generators/

