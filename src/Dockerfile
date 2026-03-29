FROM tomcat:11-jdk21-temurin-alpine

LABEL maintainer="your_email@example.com"

# Install curl for health checks
RUN apk add --no-cache curl

# Create non-root user for Tomcat
RUN addgroup -S tomcat && adduser -S tomcat -G tomcat

# Set environment variables for JVM optimization in containers
ENV CATALINA_OPTS="-XX:+UseContainerSupport \
  -XX:MaxRAMPercentage=75.0 \
  -XX:+UseG1GC \
  -XX:+ParallelRefProcEnabled \
  -XX:+AlwaysPreTouch \
  -XX:InitiatingHeapOccupancyPercent=35 \
  -XX:G1NewCollectionHeuristicPercent=20 \
  -XX:G1MaxNewGenTaskPercent=10 \
  -XX:+UnlockDiagnosticVMOptions"

# Remove unnecessary default applications
RUN rm -rf $CATALINA_HOME/webapps/ROOT \
  && rm -rf $CATALINA_HOME/webapps/docs \
  && rm -rf $CATALINA_HOME/webapps/examples \
  && rm -rf $CATALINA_HOME/webapps/manager \
  && rm -rf $CATALINA_HOME/webapps/host-manager

# Remove default users config
RUN rm -f $CATALINA_HOME/conf/tomcat-users.xml

# Create a minimal tomcat-users.xml (for Tomcat internal use only)
RUN cat > $CATALINA_HOME/conf/tomcat-users.xml << 'EOF'
<?xml version="1.0" encoding="UTF-8"?>
<tomcat-users xmlns="http://tomcat.apache.org/xml"
              xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance"
              xsi:schemaLocation="http://tomcat.apache.org/xml tomcat-users.xsd"
              version="1.0">
  <!-- No roles/users defined for security -->
</tomcat-users>
EOF

# Copy WAR file
COPY sample.war $CATALINA_HOME/webapps/ROOT.war

# Set correct permissions
RUN chown -R tomcat:tomcat $CATALINA_HOME

# Change to non-root user
USER tomcat

# Expose port 8080 (standard Tomcat port)
EXPOSE 8080

# Health check
HEALTHCHECK --interval=30s --timeout=3s --start-period=40s --retries=3 \
  CMD curl --silent --fail http://localhost:8080/ROOT || exit 1

# Start Tomcat
CMD ["catalina.sh", "run"]
