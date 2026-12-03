package de.hft.shopping;

import java.net.InetAddress;
import java.net.UnknownHostException;
import java.sql.Connection;
import java.sql.SQLException;
import javax.sql.DataSource;

import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RestController;

@RestController
public class HelloController {

	private final DataSource dataSource;

	public HelloController(DataSource dataSource) {
		this.dataSource = dataSource;
	}

	public record Hello(String message, String hostname, String database) {
	}

	@GetMapping("/hello")
	public Hello hello() throws UnknownHostException, SQLException {
		return new Hello("Good Morning!", InetAddress.getLocalHost().getHostName(), databaseName());
	}

	@GetMapping("/crash")
	public void crash() {
		throw new RuntimeException("Simulated application error");
	}

	@GetMapping("/kill")
	public void kill() {
		// Like os._exit(1) in the FastAPI backend: stop at once, no graceful shutdown.
		Runtime.getRuntime().halt(1);
	}

	private String databaseName() throws SQLException {
		try (Connection connection = dataSource.getConnection()) {
			return connection.getMetaData().getDatabaseProductName();
		}
	}
}
