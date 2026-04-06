FROM ubuntu
RUN apt-get update
RUN apt-get install -y curl
COPY entrypoint.sh /
ENTRYPOINT ["/entrypoint.sh"]
CMD ["1"]
