import com.sun.net.httpserver.Headers;
import com.sun.net.httpserver.HttpExchange;
import com.sun.net.httpserver.HttpServer;

import java.io.ByteArrayOutputStream;
import java.io.File;
import java.io.IOException;
import java.io.InputStream;
import java.io.OutputStream;
import java.io.RandomAccessFile;
import java.net.InetSocketAddress;
import java.net.URLDecoder;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.nio.file.Path;
import java.nio.file.Paths;
import java.nio.file.StandardCopyOption;
import java.util.ArrayList;
import java.util.Collections;
import java.util.HashMap;
import java.util.List;
import java.util.Map;
import java.util.UUID;
import java.util.concurrent.ConcurrentHashMap;
import java.util.concurrent.Executors;
import java.util.regex.Matcher;
import java.util.regex.Pattern;

public class ChocolettyServer {
    private static final int PORT = 8080;
    private static final Path BASE_DIR = Paths.get(".").toAbsolutePath().normalize();
    private static final Path PUBLIC_HTML = BASE_DIR.resolve("public").resolve("index.html");
    private static final Path LOCAL_ASSETS_DIR = BASE_DIR.resolve("assets").normalize();
    private static final Path MONOREPO_ASSETS_DIR = BASE_DIR.getParent().resolve("apps").resolve("user_app").resolve("assets").resolve("images").normalize();
    private static final Path ASSETS_DIR = Files.exists(LOCAL_ASSETS_DIR) ? LOCAL_ASSETS_DIR : MONOREPO_ASSETS_DIR;
    private static final Path DATA_DIR = BASE_DIR.resolve("data");
    private static final Path SEED_DATA_DIR = BASE_DIR.resolve("seed_data");
    private static final Path UPLOADS_DIR = DATA_DIR.resolve("uploads");
    private static final Path STATE_FILE = DATA_DIR.resolve("state.json");
    private static final Path ADMIN_CONFIG_FILE = DATA_DIR.resolve("admin_config.json");
    private static final Path ADMIN_ACCOUNTS_FILE = DATA_DIR.resolve("admin_accounts.jsonl");
    private static final Path CUSTOMERS_FILE = DATA_DIR.resolve("customers.jsonl");

    private static class Account {
        String username;
        String displayName;
        String password;
        int loginCount;
        String recoveryCode;

        Account(String username, String displayName, String password, int loginCount, String recoveryCode) {
            this.username = username;
            this.displayName = displayName;
            this.password = password;
            this.loginCount = loginCount;
            this.recoveryCode = recoveryCode != null ? recoveryCode : "";
        }
    }

    private static class SessionInfo {
        String username;
        int loginCountAtLogin;

        SessionInfo(String username, int loginCountAtLogin) {
            this.username = username;
            this.loginCountAtLogin = loginCountAtLogin;
        }
    }

    private static final Map<String, SessionInfo> VALID_TOKENS = new ConcurrentHashMap<>();

    public static void main(String[] args) throws Exception {
        Files.createDirectories(UPLOADS_DIR);
        seedDataIfMissing();
        ensureAdminAccounts();

        int port = PORT;
        String envPort = System.getenv("PORT");
        if (args.length > 0) {
            port = Integer.parseInt(args[0]);
        } else if (envPort != null && !envPort.trim().isEmpty()) {
            port = Integer.parseInt(envPort.trim());
        }

        HttpServer server = HttpServer.create(new InetSocketAddress("0.0.0.0", port), 64);
        server.setExecutor(Executors.newCachedThreadPool());

        server.createContext("/", exchange -> {
            String path = exchange.getRequestURI().getPath();
            if ("/".equals(path)) {
                redirect(exchange, "/user");
                return;
            }
            if ("/health".equals(path)) {
                sendJson(exchange, 200, "{\"ok\":true}");
                return;
            }
            if ("/user".equals(path) || "/user/".equals(path)) {
                serveAppHtml(exchange, "user");
                return;
            }
            if ("/admin".equals(path) || "/admin/".equals(path)) {
                serveAppHtml(exchange, "admin");
                return;
            }
            if ("/sw.js".equals(path)) {
                servePublicResource(exchange, "sw.js", "application/javascript; charset=utf-8", false);
                return;
            }
            if ("/manifest.webmanifest".equals(path)) {
                servePublicResource(exchange, "manifest.webmanifest", "application/manifest+json; charset=utf-8", false);
                return;
            }
            if ("/icon.svg".equals(path)) {
                servePublicResource(exchange, "icon.svg", "image/svg+xml", false);
                return;
            }
            if ("/vendor/tailwindcss.min.js".equals(path)) {
                servePublicResource(exchange, "vendor/tailwindcss.min.js", "application/javascript; charset=utf-8", false);
                return;
            }
            if ("/chocoletty-offline.html".equals(path)) {
                String q = exchange.getRequestURI().getRawQuery();
                boolean dl = q != null && q.contains("download=1");
                servePublicResource(exchange, "chocoletty-offline.html", "text/html; charset=utf-8", dl);
                return;
            }
            sendText(exchange, 404, "Not Found");
        });

        server.createContext("/assets/", exchange -> serveStaticFile(exchange, ASSETS_DIR, "/assets/"));
        server.createContext("/uploads/", exchange -> serveStaticFile(exchange, UPLOADS_DIR, "/uploads/"));

        // Public read + customer endpoints
        server.createContext("/api/state", ChocolettyServer::handlePublicState);
        server.createContext("/api/orders", ChocolettyServer::handleCustomerOrder);
        server.createContext("/api/tickets", ChocolettyServer::handleCustomerTicket);
        server.createContext("/api/customer/register", ChocolettyServer::handleCustomerRegister);
        server.createContext("/api/customer/login", ChocolettyServer::handleCustomerLogin);

        // Admin auth + protected admin endpoints
        server.createContext("/api/admin/login", ChocolettyServer::handleAdminLogin);
        server.createContext("/api/admin/logout", ChocolettyServer::handleAdminLogout);
        server.createContext("/api/admin/verify", ChocolettyServer::handleAdminVerify);
        server.createContext("/api/admin/password", ChocolettyServer::handleAdminCredentialsUpdate);
        server.createContext("/api/admin/recovery-code", ChocolettyServer::handleAdminRecoveryCode);
        server.createContext("/api/admin/forgot-password", ChocolettyServer::handleAdminForgotPassword);
        server.createContext("/api/admin/accounts", ChocolettyServer::handleAdminAccounts);
        server.createContext("/api/admin/state", ChocolettyServer::handleAdminStateSave);
        server.createContext("/api/upload", ChocolettyServer::handleAdminUpload);

        server.start();
        System.out.println("Chocoletty Secured Server listening on 0.0.0.0:" + port);
    }

    private static synchronized List<Account> loadAccounts(Path file) throws IOException {
        List<Account> list = new ArrayList<>();
        if (!Files.exists(file)) return list;
        List<String> lines = Files.readAllLines(file, StandardCharsets.UTF_8);
        for (String line : lines) {
            String trimmed = line.trim();
            if (trimmed.isEmpty()) continue;
            String un = extractJsonString(trimmed, "username");
            String dn = extractJsonString(trimmed, "displayName");
            String pw = extractJsonString(trimmed, "password");
            int cnt = extractJsonInt(trimmed, "loginCount");
            String rc = extractJsonString(trimmed, "recoveryCode");
            if (un != null && pw != null) {
                list.add(new Account(un, dn != null ? dn : un, pw, cnt, rc));
            }
        }
        return list;
    }

    private static synchronized void saveAccounts(Path file, List<Account> list) throws IOException {
        StringBuilder sb = new StringBuilder();
        for (Account a : list) {
            sb.append("{\"username\":\"").append(escapeJson(a.username))
              .append("\",\"displayName\":\"").append(escapeJson(a.displayName))
              .append("\",\"password\":\"").append(escapeJson(a.password))
              .append("\",\"loginCount\":").append(a.loginCount);
            if (a.recoveryCode != null && !a.recoveryCode.isEmpty()) {
                sb.append(",\"recoveryCode\":\"").append(escapeJson(a.recoveryCode)).append("\"");
            }
            sb.append("}\n");
        }
        Path tmp = file.resolveSibling(file.getFileName().toString() + ".tmp");
        Files.write(tmp, sb.toString().getBytes(StandardCharsets.UTF_8));
        Files.move(tmp, file, StandardCopyOption.REPLACE_EXISTING, StandardCopyOption.ATOMIC_MOVE);
    }

    private static void seedDataIfMissing() {
        if (!Files.exists(SEED_DATA_DIR) || !Files.isDirectory(SEED_DATA_DIR)) return;
        try (java.util.stream.Stream<Path> paths = Files.walk(SEED_DATA_DIR)) {
            paths.forEach(src -> {
                try {
                    Path rel = SEED_DATA_DIR.relativize(src);
                    String relStr = rel.toString().replace('\\', '/');
                    if (relStr.isEmpty()) return;
                    if (relStr.equals("admin_accounts.jsonl")
                            || relStr.equals("admin_config.json")
                            || relStr.equals("customers.jsonl")
                            || relStr.endsWith(".tmp")) {
                        return;
                    }
                    Path dst = DATA_DIR.resolve(rel);
                    if (Files.isDirectory(src)) {
                        Files.createDirectories(dst);
                    } else if (!Files.exists(dst)) {
                        if (dst.getParent() != null) Files.createDirectories(dst.getParent());
                        Files.copy(src, dst);
                    }
                } catch (IOException ignored) {
                }
            });
        } catch (IOException ignored) {
        }
    }

    private static synchronized void ensureAdminAccounts() throws IOException {
        if (Files.exists(ADMIN_ACCOUNTS_FILE) && Files.size(ADMIN_ACCOUNTS_FILE) > 0) return;
        String seedUser = "admin";
        String seedPass = "Choco@2026";
        if (Files.exists(ADMIN_CONFIG_FILE)) {
            String json = new String(Files.readAllBytes(ADMIN_CONFIG_FILE), StandardCharsets.UTF_8);
            String u = extractJsonString(json, "username");
            String p = extractJsonString(json, "password");
            if (u != null && !u.trim().isEmpty()) seedUser = u.trim();
            if (p != null && !p.trim().isEmpty()) seedPass = p;
        }
        String envUser = System.getenv("ADMIN_USERNAME");
        String envPass = System.getenv("ADMIN_PASSWORD");
        String envRecovery = System.getenv("ADMIN_RECOVERY_CODE");
        if (envUser != null && !envUser.trim().isEmpty()) seedUser = envUser.trim();
        if (envPass != null && !envPass.trim().isEmpty()) seedPass = envPass;
        List<Account> initial = new ArrayList<>();
        initial.add(new Account(seedUser, "Admin", seedPass, 0, envRecovery != null ? envRecovery.trim() : ""));
        saveAccounts(ADMIN_ACCOUNTS_FILE, initial);
    }

    private static SessionInfo getSession(HttpExchange exchange) {
        String token = exchange.getRequestHeaders().getFirst("X-Admin-Token");
        if (token == null) return null;
        return VALID_TOKENS.get(token);
    }

    private static boolean isAuthorized(HttpExchange exchange) {
        return getSession(exchange) != null;
    }

    private static synchronized void handleAdminLogin(HttpExchange exchange) throws IOException {
        if (!"POST".equalsIgnoreCase(exchange.getRequestMethod())) {
            sendJson(exchange, 405, "{\"error\":\"Method not allowed\"}");
            return;
        }
        ensureAdminAccounts();
        String body = new String(readAllBytes(exchange.getRequestBody()), StandardCharsets.UTF_8);
        String username = extractJsonString(body, "username");
        String password = extractJsonString(body, "password");
        if (username == null || password == null) {
            sendJson(exchange, 401, "{\"ok\":false,\"error\":\"Invalid Username or Password\"}");
            return;
        }
        List<Account> accounts = loadAccounts(ADMIN_ACCOUNTS_FILE);
        Account matched = null;
        for (Account a : accounts) {
            if (a.username.trim().equalsIgnoreCase(username.trim()) && a.password.equals(password)) {
                matched = a;
                break;
            }
        }
        if (matched == null) {
            sendJson(exchange, 401, "{\"ok\":false,\"error\":\"Invalid Username or Password\"}");
            return;
        }
        matched.loginCount += 1;
        saveAccounts(ADMIN_ACCOUNTS_FILE, accounts);
        String token = UUID.randomUUID().toString();
        VALID_TOKENS.put(token, new SessionInfo(matched.username, matched.loginCount));
        String json = "{\"ok\":true,\"token\":\"" + token + "\",\"username\":\"" + escapeJson(matched.username)
                + "\",\"displayName\":\"" + escapeJson(matched.displayName)
                + "\",\"loginCount\":" + matched.loginCount
                + ",\"hasRecoveryCode\":" + (matched.recoveryCode != null && !matched.recoveryCode.trim().isEmpty()) + "}";
        sendJson(exchange, 200, json);
    }

    private static void handleAdminLogout(HttpExchange exchange) throws IOException {
        String token = exchange.getRequestHeaders().getFirst("X-Admin-Token");
        if (token != null) VALID_TOKENS.remove(token);
        sendJson(exchange, 200, "{\"ok\":true}");
    }

    private static synchronized void handleAdminVerify(HttpExchange exchange) throws IOException {
        SessionInfo session = getSession(exchange);
        if (session == null) {
            sendJson(exchange, 401, "{\"ok\":false}");
            return;
        }
        List<Account> accounts = loadAccounts(ADMIN_ACCOUNTS_FILE);
        Account matched = null;
        for (Account a : accounts) {
            if (a.username.equalsIgnoreCase(session.username)) {
                matched = a;
                break;
            }
        }
        if (matched == null) {
            sendJson(exchange, 401, "{\"ok\":false}");
            return;
        }
        String json = "{\"ok\":true,\"username\":\"" + escapeJson(matched.username)
                + "\",\"displayName\":\"" + escapeJson(matched.displayName)
                + "\",\"loginCount\":" + session.loginCountAtLogin
                + ",\"hasRecoveryCode\":" + (matched.recoveryCode != null && !matched.recoveryCode.trim().isEmpty()) + "}";
        sendJson(exchange, 200, json);
    }

    private static synchronized void handleAdminCredentialsUpdate(HttpExchange exchange) throws IOException {
        SessionInfo session = getSession(exchange);
        if (session == null) {
            sendJson(exchange, 401, "{\"error\":\"Unauthorized\"}");
            return;
        }
        if (!"POST".equalsIgnoreCase(exchange.getRequestMethod())) {
            sendJson(exchange, 405, "{\"error\":\"Method not allowed\"}");
            return;
        }
        String body = new String(readAllBytes(exchange.getRequestBody()), StandardCharsets.UTF_8);
        String nextDisplay = extractJsonString(body, "newDisplayName");
        String nextUser = extractJsonString(body, "newUsername");
        String nextPw = extractJsonString(body, "newPassword");

        List<Account> accounts = loadAccounts(ADMIN_ACCOUNTS_FILE);
        Account target = null;
        for (Account a : accounts) {
            if (a.username.equalsIgnoreCase(session.username)) {
                target = a;
                break;
            }
        }
        if (target == null) {
            sendJson(exchange, 404, "{\"error\":\"Account not found\"}");
            return;
        }
        if (nextDisplay != null && !nextDisplay.trim().isEmpty()) {
            target.displayName = nextDisplay.trim();
        }
        if (nextUser != null && nextUser.trim().length() >= 3) {
            target.username = nextUser.trim();
            session.username = target.username;
        }
        if (nextPw != null && !nextPw.trim().isEmpty()) {
            if (nextPw.trim().length() < 4) {
                sendJson(exchange, 400, "{\"error\":\"Password must be at least 4 characters\"}");
                return;
            }
            target.password = nextPw.trim();
        }
        saveAccounts(ADMIN_ACCOUNTS_FILE, accounts);
        sendJson(exchange, 200, "{\"ok\":true,\"username\":\"" + escapeJson(target.username) + "\",\"displayName\":\"" + escapeJson(target.displayName) + "\"}");
    }

    private static synchronized void handleAdminRecoveryCode(HttpExchange exchange) throws IOException {
        SessionInfo session = getSession(exchange);
        if (session == null) {
            sendJson(exchange, 401, "{\"error\":\"Unauthorized\"}");
            return;
        }
        if (!"POST".equalsIgnoreCase(exchange.getRequestMethod())) {
            sendJson(exchange, 405, "{\"error\":\"Method not allowed\"}");
            return;
        }
        String body = new String(readAllBytes(exchange.getRequestBody()), StandardCharsets.UTF_8);
        String nextRecovery = extractJsonString(body, "recoveryCode");
        if (nextRecovery == null || nextRecovery.trim().length() < 4) {
            sendJson(exchange, 400, "{\"error\":\"Recovery Code must be at least 4 characters\"}");
            return;
        }
        List<Account> accounts = loadAccounts(ADMIN_ACCOUNTS_FILE);
        Account target = null;
        for (Account a : accounts) {
            if (a.username.equalsIgnoreCase(session.username)) {
                target = a;
                break;
            }
        }
        if (target == null) {
            sendJson(exchange, 404, "{\"error\":\"Account not found\"}");
            return;
        }
        target.recoveryCode = nextRecovery.trim();
        saveAccounts(ADMIN_ACCOUNTS_FILE, accounts);
        sendJson(exchange, 200, "{\"ok\":true,\"hasRecoveryCode\":true}");
    }

    private static synchronized void handleAdminForgotPassword(HttpExchange exchange) throws IOException {
        if (!"POST".equalsIgnoreCase(exchange.getRequestMethod())) {
            sendJson(exchange, 405, "{\"error\":\"Method not allowed\"}");
            return;
        }
        ensureAdminAccounts();
        String body = new String(readAllBytes(exchange.getRequestBody()), StandardCharsets.UTF_8);
        String username = extractJsonString(body, "username");
        String recoveryCode = extractJsonString(body, "recoveryCode");
        String newPassword = extractJsonString(body, "newPassword");
        if (username == null || username.trim().isEmpty()
                || recoveryCode == null || recoveryCode.trim().isEmpty()
                || newPassword == null || newPassword.trim().length() < 4) {
            sendJson(exchange, 400, "{\"ok\":false,\"error\":\"Enter Username, Recovery Code, and New Password (4+ chars)\"}");
            return;
        }
        List<Account> accounts = loadAccounts(ADMIN_ACCOUNTS_FILE);
        Account target = null;
        for (Account a : accounts) {
            if (a.username.trim().equalsIgnoreCase(username.trim())) {
                target = a;
                break;
            }
        }
        if (target == null) {
            sendJson(exchange, 401, "{\"ok\":false,\"error\":\"Invalid Username or Recovery Code\"}");
            return;
        }
        String supplied = recoveryCode.trim();
        String envRecovery = System.getenv("ADMIN_RECOVERY_CODE");
        boolean matchesAccount = target.recoveryCode != null && !target.recoveryCode.trim().isEmpty()
                && target.recoveryCode.trim().equals(supplied);
        boolean matchesEnv = envRecovery != null && !envRecovery.trim().isEmpty()
                && envRecovery.trim().equals(supplied);
        if (!matchesAccount && !matchesEnv) {
            sendJson(exchange, 401, "{\"ok\":false,\"error\":\"Invalid Username or Recovery Code\"}");
            return;
        }
        target.password = newPassword.trim();
        saveAccounts(ADMIN_ACCOUNTS_FILE, accounts);
        final String targetUser = target.username;
        VALID_TOKENS.entrySet().removeIf(entry -> entry.getValue().username.equalsIgnoreCase(targetUser));
        sendJson(exchange, 200, "{\"ok\":true,\"username\":\"" + escapeJson(target.username) + "\",\"displayName\":\"" + escapeJson(target.displayName) + "\"}");
    }

    private static synchronized void handleAdminAccounts(HttpExchange exchange) throws IOException {
        SessionInfo session = getSession(exchange);
        if (session == null) {
            sendJson(exchange, 401, "{\"error\":\"Unauthorized\"}");
            return;
        }
        String method = exchange.getRequestMethod();
        List<Account> accounts = loadAccounts(ADMIN_ACCOUNTS_FILE);

        if ("GET".equalsIgnoreCase(method)) {
            StringBuilder sb = new StringBuilder("[");
            for (int i = 0; i < accounts.size(); i++) {
                Account a = accounts.get(i);
                if (i > 0) sb.append(",");
                sb.append("{\"username\":\"").append(escapeJson(a.username))
                  .append("\",\"displayName\":\"").append(escapeJson(a.displayName))
                  .append("\",\"loginCount\":").append(a.loginCount).append("}");
            }
            sb.append("]");
            sendJson(exchange, 200, sb.toString());
            return;
        }

        if ("POST".equalsIgnoreCase(method)) {
            String body = new String(readAllBytes(exchange.getRequestBody()), StandardCharsets.UTF_8);
            String displayName = extractJsonString(body, "displayName");
            String username = extractJsonString(body, "username");
            String password = extractJsonString(body, "password");
            if (displayName == null || displayName.trim().isEmpty()
                    || username == null || username.trim().length() < 3
                    || password == null || password.trim().length() < 4) {
                sendJson(exchange, 400, "{\"error\":\"Enter valid Name, Username (3+ chars), and Password (4+ chars)\"}");
                return;
            }
            for (Account existing : accounts) {
                if (existing.username.equalsIgnoreCase(username.trim())) {
                    sendJson(exchange, 409, "{\"error\":\"Username already exists\"}");
                    return;
                }
            }
            accounts.add(new Account(username.trim(), displayName.trim(), password.trim(), 0, ""));
            saveAccounts(ADMIN_ACCOUNTS_FILE, accounts);
            sendJson(exchange, 200, "{\"ok\":true}");
            return;
        }

        if ("DELETE".equalsIgnoreCase(method)) {
            Map<String, String> params = parseQuery(exchange.getRequestURI().getRawQuery());
            String targetUser = params.get("username");
            if (targetUser == null || targetUser.equalsIgnoreCase(session.username)) {
                sendJson(exchange, 400, "{\"error\":\"Cannot remove the currently signed-in account\"}");
                return;
            }
            accounts.removeIf(a -> a.username.equalsIgnoreCase(targetUser));
            saveAccounts(ADMIN_ACCOUNTS_FILE, accounts);
            sendJson(exchange, 200, "{\"ok\":true}");
            return;
        }

        sendJson(exchange, 405, "{\"error\":\"Method not allowed\"}");
    }

    private static synchronized void handleCustomerRegister(HttpExchange exchange) throws IOException {
        if (!"POST".equalsIgnoreCase(exchange.getRequestMethod())) {
            sendJson(exchange, 405, "{\"error\":\"Method not allowed\"}");
            return;
        }
        String body = new String(readAllBytes(exchange.getRequestBody()), StandardCharsets.UTF_8);
        String name = extractJsonString(body, "name");
        String phone = extractJsonString(body, "phone");
        String password = extractJsonString(body, "password");
        if (name == null || name.trim().isEmpty() || phone == null || phone.trim().length() < 7 || password == null || password.trim().length() < 4) {
            sendJson(exchange, 400, "{\"error\":\"Enter Name, valid Phone, and Password (4+ chars)\"}");
            return;
        }
        List<Account> customers = loadAccounts(CUSTOMERS_FILE);
        for (Account c : customers) {
            if (c.username.equalsIgnoreCase(phone.trim())) {
                sendJson(exchange, 409, "{\"error\":\"Phone already registered. Please Sign In.\"}");
                return;
            }
        }
        Account created = new Account(phone.trim(), name.trim(), password.trim(), 1, "");
        customers.add(created);
        saveAccounts(CUSTOMERS_FILE, customers);
        sendJson(exchange, 200, "{\"ok\":true,\"name\":\"" + escapeJson(created.displayName) + "\",\"phone\":\"" + escapeJson(created.username) + "\",\"loginCount\":1}");
    }

    private static synchronized void handleCustomerLogin(HttpExchange exchange) throws IOException {
        if (!"POST".equalsIgnoreCase(exchange.getRequestMethod())) {
            sendJson(exchange, 405, "{\"error\":\"Method not allowed\"}");
            return;
        }
        String body = new String(readAllBytes(exchange.getRequestBody()), StandardCharsets.UTF_8);
        String phone = extractJsonString(body, "phone");
        String password = extractJsonString(body, "password");
        if (phone == null || password == null) {
            sendJson(exchange, 401, "{\"error\":\"Invalid phone or password\"}");
            return;
        }
        List<Account> customers = loadAccounts(CUSTOMERS_FILE);
        Account matched = null;
        for (Account c : customers) {
            if (c.username.equalsIgnoreCase(phone.trim()) && c.password.equals(password)) {
                matched = c;
                break;
            }
        }
        if (matched == null) {
            sendJson(exchange, 401, "{\"error\":\"Invalid phone or password\"}");
            return;
        }
        matched.loginCount += 1;
        saveAccounts(CUSTOMERS_FILE, customers);
        sendJson(exchange, 200, "{\"ok\":true,\"name\":\"" + escapeJson(matched.displayName) + "\",\"phone\":\"" + escapeJson(matched.username) + "\",\"loginCount\":" + matched.loginCount + "}");
    }

    private static void handlePublicState(HttpExchange exchange) throws IOException {
        String method = exchange.getRequestMethod();
        if ("GET".equalsIgnoreCase(method)) {
            if (!Files.exists(STATE_FILE)) {
                sendJson(exchange, 200, "{}");
                return;
            }
            byte[] data = Files.readAllBytes(STATE_FILE);
            Headers headers = exchange.getResponseHeaders();
            headers.set("Content-Type", "application/json; charset=utf-8");
            headers.set("Cache-Control", "no-store");
            exchange.sendResponseHeaders(200, data.length);
            try (OutputStream os = exchange.getResponseBody()) {
                os.write(data);
            }
            return;
        }
        if ("POST".equalsIgnoreCase(method)) {
            if (Files.exists(STATE_FILE) && Files.size(STATE_FILE) > 4 && !isAuthorized(exchange)) {
                sendJson(exchange, 401, "{\"error\":\"Admin login required\"}");
                return;
            }
            byte[] body = readAllBytes(exchange.getRequestBody());
            writeStateAtomically(body);
            sendJson(exchange, 200, "{\"ok\":true}");
            return;
        }
        sendJson(exchange, 405, "{\"error\":\"Method not allowed\"}");
    }

    private static void handleAdminStateSave(HttpExchange exchange) throws IOException {
        if (!isAuthorized(exchange)) {
            sendJson(exchange, 401, "{\"error\":\"Admin login required\"}");
            return;
        }
        if (!"POST".equalsIgnoreCase(exchange.getRequestMethod())) {
            sendJson(exchange, 405, "{\"error\":\"Method not allowed\"}");
            return;
        }
        byte[] body = readAllBytes(exchange.getRequestBody());
        writeStateAtomically(body);
        sendJson(exchange, 200, "{\"ok\":true}");
    }

    private static void handleCustomerOrder(HttpExchange exchange) throws IOException {
        if (!"POST".equalsIgnoreCase(exchange.getRequestMethod())) {
            sendJson(exchange, 405, "{\"error\":\"Method not allowed\"}");
            return;
        }
        String orderJson = new String(readAllBytes(exchange.getRequestBody()), StandardCharsets.UTF_8).trim();
        if (!orderJson.startsWith("{") || !orderJson.endsWith("}")) {
            sendJson(exchange, 400, "{\"error\":\"Invalid order payload\"}");
            return;
        }
        synchronized (ChocolettyServer.class) {
            if (!Files.exists(STATE_FILE)) {
                sendJson(exchange, 409, "{\"error\":\"Store not initialized\"}");
                return;
            }
            String current = new String(Files.readAllBytes(STATE_FILE), StandardCharsets.UTF_8);
            String updated = prependToJsonArray(current, "orders", orderJson);
            writeStateAtomically(updated.getBytes(StandardCharsets.UTF_8));
        }
        sendJson(exchange, 200, "{\"ok\":true}");
    }

    private static void handleCustomerTicket(HttpExchange exchange) throws IOException {
        if (!"POST".equalsIgnoreCase(exchange.getRequestMethod())) {
            sendJson(exchange, 405, "{\"error\":\"Method not allowed\"}");
            return;
        }
        String ticketJson = new String(readAllBytes(exchange.getRequestBody()), StandardCharsets.UTF_8).trim();
        if (!ticketJson.startsWith("{") || !ticketJson.endsWith("}")) {
            sendJson(exchange, 400, "{\"error\":\"Invalid ticket payload\"}");
            return;
        }
        synchronized (ChocolettyServer.class) {
            if (!Files.exists(STATE_FILE)) {
                sendJson(exchange, 409, "{\"error\":\"Store not initialized\"}");
                return;
            }
            String current = new String(Files.readAllBytes(STATE_FILE), StandardCharsets.UTF_8);
            String updated = prependToJsonArray(current, "tickets", ticketJson);
            writeStateAtomically(updated.getBytes(StandardCharsets.UTF_8));
        }
        sendJson(exchange, 200, "{\"ok\":true}");
    }

    private static String prependToJsonArray(String json, String arrayKey, String itemJson) {
        String needle = "\"" + arrayKey + "\":[";
        int idx = json.indexOf(needle);
        if (idx == -1) return json;
        int insertPos = idx + needle.length();
        int restIdx = insertPos;
        while (restIdx < json.length() && Character.isWhitespace(json.charAt(restIdx))) {
            restIdx++;
        }
        boolean isEmpty = restIdx < json.length() && json.charAt(restIdx) == ']';
        return json.substring(0, insertPos) + itemJson + (isEmpty ? "" : ",") + json.substring(insertPos);
    }

    private static synchronized void writeStateAtomically(byte[] body) throws IOException {
        Path tmp = DATA_DIR.resolve("state.json.tmp");
        Files.write(tmp, body);
        Files.move(tmp, STATE_FILE, StandardCopyOption.REPLACE_EXISTING, StandardCopyOption.ATOMIC_MOVE);
    }

    private static void handleAdminUpload(HttpExchange exchange) throws IOException {
        if (!isAuthorized(exchange)) {
            sendJson(exchange, 401, "{\"error\":\"Admin login required to upload media\"}");
            return;
        }
        if (!"POST".equalsIgnoreCase(exchange.getRequestMethod())) {
            sendJson(exchange, 405, "{\"error\":\"Method not allowed\"}");
            return;
        }

        Map<String, String> params = parseQuery(exchange.getRequestURI().getRawQuery());
        String rawName = params.getOrDefault("filename", "upload.bin");
        String safeName = rawName.replaceAll("[^a-zA-Z0-9._-]", "_");
        if (safeName.isEmpty() || safeName.startsWith(".")) {
            safeName = "file_" + safeName;
        }
        String storedName = System.currentTimeMillis() + "_" + safeName;
        Path dest = UPLOADS_DIR.resolve(storedName).normalize();
        if (!dest.startsWith(UPLOADS_DIR)) {
            sendJson(exchange, 400, "{\"error\":\"Invalid filename\"}");
            return;
        }

        try (InputStream is = exchange.getRequestBody()) {
            Files.copy(is, dest, StandardCopyOption.REPLACE_EXISTING);
        }

        String json = "{\"url\":\"/uploads/" + storedName + "\",\"fileName\":\"" + escapeJson(rawName) + "\"}";
        sendJson(exchange, 200, json);
    }

    private static void redirect(HttpExchange exchange, String target) throws IOException {
        exchange.getResponseHeaders().set("Location", target);
        exchange.sendResponseHeaders(302, -1);
        exchange.close();
    }

    private static void serveAppHtml(HttpExchange exchange, String defaultMode) throws IOException {
        if (!Files.exists(PUBLIC_HTML)) {
            sendText(exchange, 404, "Missing public/index.html");
            return;
        }
        String html = new String(Files.readAllBytes(PUBLIC_HTML), StandardCharsets.UTF_8);
        String injection = "<script>window.CHOCOLETTY_DEFAULT_MODE = '" + defaultMode + "';</script>";
        html = html.replace("<!--MODE_INJECT-->", injection);
        byte[] bytes = html.getBytes(StandardCharsets.UTF_8);
        Headers headers = exchange.getResponseHeaders();
        headers.set("Content-Type", "text/html; charset=utf-8");
        headers.set("Cache-Control", "no-store");
        exchange.sendResponseHeaders(200, bytes.length);
        try (OutputStream os = exchange.getResponseBody()) {
            os.write(bytes);
        }
    }

    private static void servePublicResource(HttpExchange exchange, String fileName, String contentType, boolean asAttachment) throws IOException {
        Path p = BASE_DIR.resolve("public").resolve(fileName).normalize();
        if (!p.startsWith(BASE_DIR.resolve("public")) || !Files.exists(p)) {
            sendText(exchange, 404, "Not Found");
            return;
        }
        byte[] bytes = Files.readAllBytes(p);
        Headers headers = exchange.getResponseHeaders();
        headers.set("Content-Type", contentType);
        headers.set("Cache-Control", "no-cache");
        if ("sw.js".equals(fileName)) {
            headers.set("Service-Worker-Allowed", "/");
        }
        if (asAttachment) {
            headers.set("Content-Disposition", "attachment; filename=\"Chocoletty_Treat_Offline.html\"");
        }
        exchange.sendResponseHeaders(200, bytes.length);
        try (OutputStream os = exchange.getResponseBody()) {
            os.write(bytes);
        }
    }

    private static void serveStaticFile(HttpExchange exchange, Path rootDir, String prefix) throws IOException {
        String reqPath = exchange.getRequestURI().getPath();
        if (!reqPath.startsWith(prefix)) {
            sendText(exchange, 404, "Not Found");
            return;
        }
        String rel = URLDecoder.decode(reqPath.substring(prefix.length()), "UTF-8");
        if (rel.contains("..") || rel.isEmpty()) {
            sendText(exchange, 400, "Invalid path");
            return;
        }
        Path filePath = rootDir.resolve(rel).normalize();
        if (!filePath.startsWith(rootDir) || !Files.exists(filePath) || Files.isDirectory(filePath)) {
            sendText(exchange, 404, "File Not Found");
            return;
        }

        File file = filePath.toFile();
        long length = file.length();
        String mime = guessMime(file.getName());
        Headers headers = exchange.getResponseHeaders();
        headers.set("Content-Type", mime);
        headers.set("Accept-Ranges", "bytes");

        String rangeHeader = exchange.getRequestHeaders().getFirst("Range");
        if (rangeHeader != null && rangeHeader.startsWith("bytes=")) {
            String[] parts = rangeHeader.substring(6).split("-", 2);
            long start = parts[0].isEmpty() ? 0 : Long.parseLong(parts[0]);
            long end = (parts.length > 1 && !parts[1].isEmpty()) ? Long.parseLong(parts[1]) : (length - 1);
            if (start < 0) start = 0;
            if (end >= length) end = length - 1;
            if (start > end) {
                headers.set("Content-Range", "bytes */" + length);
                exchange.sendResponseHeaders(416, -1);
                exchange.close();
                return;
            }
            long contentLen = end - start + 1;
            headers.set("Content-Range", "bytes " + start + "-" + end + "/" + length);
            exchange.sendResponseHeaders(206, contentLen);
            try (RandomAccessFile raf = new RandomAccessFile(file, "r");
                 OutputStream os = exchange.getResponseBody()) {
                raf.seek(start);
                byte[] buf = new byte[65536];
                long remaining = contentLen;
                while (remaining > 0) {
                    int read = raf.read(buf, 0, (int) Math.min(buf.length, remaining));
                    if (read == -1) break;
                    os.write(buf, 0, read);
                    remaining -= read;
                }
            }
            return;
        }

        exchange.sendResponseHeaders(200, length);
        try (InputStream is = Files.newInputStream(filePath);
             OutputStream os = exchange.getResponseBody()) {
            byte[] buf = new byte[65536];
            int read;
            while ((read = is.read(buf)) != -1) {
                os.write(buf, 0, read);
            }
        }
    }

    private static String guessMime(String name) {
        String lower = name.toLowerCase();
        if (lower.endsWith(".mp4")) return "video/mp4";
        if (lower.endsWith(".webm")) return "video/webm";
        if (lower.endsWith(".mov")) return "video/quicktime";
        if (lower.endsWith(".jpg") || lower.endsWith(".jpeg")) return "image/jpeg";
        if (lower.endsWith(".png")) return "image/png";
        if (lower.endsWith(".webp")) return "image/webp";
        if (lower.endsWith(".svg")) return "image/svg+xml";
        if (lower.endsWith(".js")) return "application/javascript; charset=utf-8";
        if (lower.endsWith(".css")) return "text/css; charset=utf-8";
        if (lower.endsWith(".html")) return "text/html; charset=utf-8";
        if (lower.endsWith(".webmanifest")) return "application/manifest+json; charset=utf-8";
        if (lower.endsWith(".json")) return "application/json";
        return "application/octet-stream";
    }

    private static Map<String, String> parseQuery(String rawQuery) throws IOException {
        Map<String, String> map = new HashMap<>();
        if (rawQuery == null || rawQuery.isEmpty()) return map;
        for (String pair : rawQuery.split("&")) {
            int idx = pair.indexOf('=');
            if (idx > 0) {
                String k = URLDecoder.decode(pair.substring(0, idx), "UTF-8");
                String v = URLDecoder.decode(pair.substring(idx + 1), "UTF-8");
                map.put(k, v);
            }
        }
        return map;
    }

    private static byte[] readAllBytes(InputStream is) throws IOException {
        ByteArrayOutputStream buffer = new ByteArrayOutputStream();
        byte[] data = new byte[16384];
        int nRead;
        while ((nRead = is.read(data, 0, data.length)) != -1) {
            buffer.write(data, 0, nRead);
        }
        return buffer.toByteArray();
    }

    private static void sendJson(HttpExchange exchange, int code, String json) throws IOException {
        byte[] bytes = json.getBytes(StandardCharsets.UTF_8);
        Headers headers = exchange.getResponseHeaders();
        headers.set("Content-Type", "application/json; charset=utf-8");
        headers.set("Cache-Control", "no-store");
        exchange.sendResponseHeaders(code, bytes.length);
        try (OutputStream os = exchange.getResponseBody()) {
            os.write(bytes);
        }
    }

    private static void sendText(HttpExchange exchange, int code, String text) throws IOException {
        byte[] bytes = text.getBytes(StandardCharsets.UTF_8);
        exchange.getResponseHeaders().set("Content-Type", "text/plain; charset=utf-8");
        exchange.sendResponseHeaders(code, bytes.length);
        try (OutputStream os = exchange.getResponseBody()) {
            os.write(bytes);
        }
    }

    private static String extractJsonString(String json, String key) {
        Pattern p = Pattern.compile("\"" + Pattern.quote(key) + "\"\\s*:\\s*\"((?:\\\\.|[^\"\\\\])*)\"");
        Matcher m = p.matcher(json);
        if (m.find()) {
            return m.group(1).replace("\\\"", "\"").replace("\\\\", "\\");
        }
        return null;
    }

    private static int extractJsonInt(String json, String key) {
        Pattern p = Pattern.compile("\"" + Pattern.quote(key) + "\"\\s*:\\s*(\\d+)");
        Matcher m = p.matcher(json);
        if (m.find()) {
            try { return Integer.parseInt(m.group(1)); } catch (NumberFormatException ignored) {}
        }
        return 0;
    }

    private static String escapeJson(String s) {
        return s.replace("\\", "\\\\").replace("\"", "\\\"");
    }
}
