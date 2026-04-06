# Use official Apache HTTPD image
FROM httpd:2.4

# Remove default content
RUN rm -rf /usr/local/apache2/htdocs/*

# Copy static webpage into container
COPY index.html /usr/local/apache2/htdocs/

# Expose port 80
EXPOSE 80
