FROM ubuntu
RUN apt-get update
RUN apt-get install -y gcc
RUN apt-get update
RUN apt-get install -y gcc-multilib
COPY stream.c /
COPY entrypoint.sh /
ENTRYPOINT ["/entrypoint.sh"]
CMD ["1", "1", "1", "runc"]