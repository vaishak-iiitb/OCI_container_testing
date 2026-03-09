FROM ubuntu
RUN apt-get update
RUN apt-get install -y sysbench
RUN apt-get install -y python3
COPY mergeCSV.py /
COPY entrypoint.sh /
ENTRYPOINT ["/entrypoint.sh"]
CMD ["1", "1", "1", "runc"]