FROM ubuntu
RUN apt-get update && apt-get install -y curl iproute2 sysstat
COPY entrypoint.sh /
ENTRYPOINT ["/entrypoint.sh"]
CMD ["1"]
