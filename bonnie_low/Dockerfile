FROM ubuntu
RUN apt-get update && apt-get install -y bonnie++ linux-tools-generic linux-tools-common sysstat iproute2
COPY entrypoint.sh /
ENTRYPOINT ["/entrypoint.sh"]
CMD ["1"]