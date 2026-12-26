import com.sun.net.httpserver.Headers;
import com.sun.net.httpserver.HttpExchange;
import com.sun.net.httpserver.HttpServer;

import java.io.ByteArrayOutputStream;
import java.io.File;
import java.io.IOException;
import java.io.InputStream;
import java.io.OutputStream;
import java.io.RandomAccessFile;
import java.net.HttpURLConnection;
import java.net.InetSocketAddress;
import java.net.URL;
import java.net.URLDecoder;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.nio.file.Path;
import java.nio.file.Paths;
import java.nio.file.StandardCopyOption;
import java.security.MessageDigest;
import java.time.Instant;
import java.util.ArrayList;
import java.util.Base64;
import java.util.Collections;
import java.util.HashMap;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.Set;
import java.util.UUID;
import java.util.concurrent.ConcurrentHashMap;
import java.util.concurrent.Executors;
import java.util.regex.Matcher;
import java.util.regex.Pattern;
import javax.crypto.Mac;
import javax.crypto.spec.SecretKeySpec;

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

        Account(String username, String displayName, String password, int loginCount) {
            this.username = username;
            this.displayName = displayName;
            this.password = password;
            this.loginCount = loginCount;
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

    private static class PendingRazorpayOrder {
        String razorpayOrderId;
        String customer;
        String phone;
        String address;
        Double destLat;
        Double destLng;
        Double destAccuracy;
        String itemsJson;
        int subtotal;
        int deliveryFee;
        int total;
        long amountPaise;
        long createdAtMs;
        String completedOrderJson;
    }

    private static final Map<String, SessionInfo> VALID_TOKENS = new ConcurrentHashMap<>();
    private static final Map<String, PendingRazorpayOrder> PENDING_RZP_ORDERS = new ConcurrentHashMap<>();
    private static final Set<String> PROCESSED_RZP_PAYMENTS = ConcurrentHashMap.newKeySet();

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

        // Razorpay payment endpoints
        server.createContext("/api/razorpay/config", ChocolettyServer::handleRazorpayConfig);
        server.createContext("/api/razorpay/create-order", ChocolettyServer::handleRazorpayCreateOrder);
        server.createContext("/api/razorpay/verify", ChocolettyServer::handleRazorpayVerify);
        server.createContext("/api/razorpay/webhook", ChocolettyServer::handleRazorpayWebhook);

        // Admin auth + protected admin endpoints
        server.createContext("/api/admin/login", ChocolettyServer::handleAdminLogin);
        server.createContext("/api/admin/logout", ChocolettyServer::handleAdminLogout);
        server.createContext("/api/admin/verify", ChocolettyServer::handleAdminVerify);
        server.createContext("/api/admin/password", ChocolettyServer::handleAdminCredentialsUpdate);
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
            if (un != null && pw != null) {
                list.add(new Account(un, dn != null ? dn : un, pw, cnt));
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
              .append("\",\"loginCount\":").append(a.loginCount).append("}\n");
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
        if (envUser != null && !envUser.trim().isEmpty()) seedUser = envUser.trim();
        if (envPass != null && !envPass.trim().isEmpty()) seedPass = envPass;
        List<Account> initial = new ArrayList<>();
        initial.add(new Account(seedUser, "Admin", seedPass, 0));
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
                + "\",\"loginCount\":" + matched.loginCount + "}";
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
                + "\",\"loginCount\":" + session.loginCountAtLogin + "}";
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

    private static synchronized void handleAdminForgotPassword(HttpExchange exchange) throws IOException {
        if (!"POST".equalsIgnoreCase(exchange.getRequestMethod())) {
            sendJson(exchange, 405, "{\"error\":\"Method not allowed\"}");
            return;
        }
        ensureAdminAccounts();
        String body = new String(readAllBytes(exchange.getRequestBody()), StandardCharsets.UTF_8);
        String username = extractJsonString(body, "username");
        String newPassword = extractJsonString(body, "newPassword");
        if (username == null || username.trim().isEmpty()
                || newPassword == null || newPassword.trim().length() < 4) {
            sendJson(exchange, 400, "{\"ok\":false,\"error\":\"Enter Username and New Password (4+ chars)\"}");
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
            sendJson(exchange, 404, "{\"ok\":false,\"error\":\"Username not found\"}");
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
            accounts.add(new Account(username.trim(), displayName.trim(), password.trim(), 0));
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
        Account created = new Account(phone.trim(), name.trim(), password.trim(), 1);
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
        String payMethod = extractJsonString(orderJson, "payMethod");
        String payId = extractJsonString(orderJson, "payId");
        boolean isCod = payMethod != null && payMethod.toLowerCase().contains("cash on delivery");
        boolean isUpiDirect = payMethod != null && payMethod.toLowerCase().contains("upi qr");
        boolean isRzpId = payId != null && payId.startsWith("pay_");
        if (!isCod && isRzpId) {
            sendJson(exchange, 400, "{\"error\":\"Razorpay payments must be verified via /api/razorpay/verify\"}");
            return;
        }
        if (isUpiDirect) {
            String utr = extractJsonString(orderJson, "utr");
            if (utr == null || utr.trim().replaceAll("[^a-zA-Z0-9]", "").length() < 6) {
                sendJson(exchange, 400, "{\"error\":\"Enter a valid UPI UTR / Transaction Reference number\"}");
                return;
            }
            // Never allow client to spoof paymentVerified=true on direct UPI orders
            orderJson = orderJson.replaceAll("\"paymentVerified\"\\s*:\\s*true", "\"paymentVerified\":false");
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

    // =========================================================
    // RAZORPAY LIVE / TEST PAYMENT INTEGRATION
    // =========================================================
    private static String getEnvTrimmed(String name) {
        String v = System.getenv(name);
        if (v == null) return "";
        return v.trim();
    }

    private static String getRazorpayKeyId() {
        return getEnvTrimmed("RAZORPAY_KEY_ID");
    }

    private static String getRazorpayKeySecret() {
        return getEnvTrimmed("RAZORPAY_KEY_SECRET");
    }

    private static String getRazorpayWebhookSecret() {
        return getEnvTrimmed("RAZORPAY_WEBHOOK_SECRET");
    }

    private static boolean isRazorpayConfigured() {
        return !getRazorpayKeyId().isEmpty() && !getRazorpayKeySecret().isEmpty();
    }

    private static String detectRazorpayMode(String keyId) {
        if (keyId == null || keyId.isEmpty()) return null;
        if (keyId.startsWith("rzp_live_")) return "live";
        if (keyId.startsWith("rzp_test_")) return "test";
        return "configured";
    }

    private static void handleRazorpayConfig(HttpExchange exchange) throws IOException {
        if (!"GET".equalsIgnoreCase(exchange.getRequestMethod())) {
            sendJson(exchange, 405, "{\"error\":\"Method not allowed\"}");
            return;
        }
        boolean configured = isRazorpayConfigured();
        String keyId = configured ? getRazorpayKeyId() : "";
        String mode = configured ? detectRazorpayMode(keyId) : null;
        boolean webhookConfigured = !getRazorpayWebhookSecret().isEmpty();
        String json = "{\"configured\":" + configured
                + ",\"keyId\":" + (configured ? "\"" + escapeJson(keyId) + "\"" : "null")
                + ",\"mode\":" + (mode != null ? "\"" + escapeJson(mode) + "\"" : "null")
                + ",\"webhookConfigured\":" + webhookConfigured + "}";
        sendJson(exchange, 200, json);
    }

    private static void cleanupOldPendingOrders() {
        long cutoff = System.currentTimeMillis() - (2L * 60L * 60L * 1000L);
        PENDING_RZP_ORDERS.entrySet().removeIf(e -> e.getValue().createdAtMs < cutoff);
    }

    @SuppressWarnings("unchecked")
    private static void handleRazorpayCreateOrder(HttpExchange exchange) throws IOException {
        if (!"POST".equalsIgnoreCase(exchange.getRequestMethod())) {
            sendJson(exchange, 405, "{\"error\":\"Method not allowed\"}");
            return;
        }
        if (!isRazorpayConfigured()) {
            sendJson(exchange, 503, "{\"ok\":false,\"error\":\"Razorpay is not configured on the server yet. Set RAZORPAY_KEY_ID and RAZORPAY_KEY_SECRET in Render Environment.\"}");
            return;
        }
        cleanupOldPendingOrders();
        String body = new String(readAllBytes(exchange.getRequestBody()), StandardCharsets.UTF_8);
        Object parsedObj;
        try {
            parsedObj = new MiniJsonParser(body).parse();
        } catch (Exception ex) {
            sendJson(exchange, 400, "{\"ok\":false,\"error\":\"Invalid JSON request body\"}");
            return;
        }
        if (!(parsedObj instanceof Map)) {
            sendJson(exchange, 400, "{\"ok\":false,\"error\":\"Invalid JSON object\"}");
            return;
        }
        Map<String, Object> req = (Map<String, Object>) parsedObj;
        String name = asString(req.get("name")).trim();
        String phone = asString(req.get("phone")).trim();
        String address = asString(req.get("address")).trim();
        Double destLat = asDouble(req.get("destLat"));
        Double destLng = asDouble(req.get("destLng"));
        Double destAccuracy = asDouble(req.get("destAccuracy"));
        Object rawItems = req.get("items");

        if (name.isEmpty() || phone.isEmpty() || address.isEmpty()) {
            sendJson(exchange, 400, "{\"ok\":false,\"error\":\"Name, phone, and delivery address are required.\"}");
            return;
        }
        if (!(rawItems instanceof List) || ((List<?>) rawItems).isEmpty()) {
            sendJson(exchange, 400, "{\"ok\":false,\"error\":\"Cart is empty.\"}");
            return;
        }

        // Load authoritative product prices from state.json
        Map<String, Map<String, Object>> productMap = new HashMap<>();
        synchronized (ChocolettyServer.class) {
            if (!Files.exists(STATE_FILE)) {
                sendJson(exchange, 409, "{\"ok\":false,\"error\":\"Store not initialized\"}");
                return;
            }
            String stateStr = new String(Files.readAllBytes(STATE_FILE), StandardCharsets.UTF_8);
            try {
                Object stateObj = new MiniJsonParser(stateStr).parse();
                if (stateObj instanceof Map) {
                    Object prods = ((Map<String, Object>) stateObj).get("products");
                    if (prods instanceof List) {
                        for (Object p : (List<?>) prods) {
                            if (p instanceof Map) {
                                Map<String, Object> pm = (Map<String, Object>) p;
                                String pid = asString(pm.get("id"));
                                if (!pid.isEmpty()) {
                                    productMap.put(pid, pm);
                                }
                            }
                        }
                    }
                }
            } catch (Exception ex) {
                sendJson(exchange, 500, "{\"ok\":false,\"error\":\"Could not read store catalog prices\"}");
                return;
            }
        }

        int subtotal = 0;
        StringBuilder itemsJson = new StringBuilder("[");
        int count = 0;
        for (Object itemObj : (List<?>) rawItems) {
            if (!(itemObj instanceof Map)) {
                sendJson(exchange, 400, "{\"ok\":false,\"error\":\"Invalid cart item\"}");
                return;
            }
            Map<String, Object> item = (Map<String, Object>) itemObj;
            String productId = asString(item.get("productId")).trim();
            int qty = asInt(item.get("qty"), 0);
            if (qty <= 0 || qty > 99) {
                sendJson(exchange, 400, "{\"ok\":false,\"error\":\"Invalid quantity for item\"}");
                return;
            }
            Map<String, Object> prod = productMap.get(productId);
            if (prod == null) {
                sendJson(exchange, 400, "{\"ok\":false,\"error\":\"Product not found: " + escapeJson(productId) + "\"}");
                return;
            }
            int unitPrice = asInt(prod.get("price"), -1);
            if (unitPrice <= 0) {
                sendJson(exchange, 400, "{\"ok\":false,\"error\":\"Invalid catalog price for product\"}");
                return;
            }
            String title = asString(prod.get("name"));
            if (title.isEmpty()) title = asString(item.get("title"));
            String imageSrc = "";
            Object imagesObj = prod.get("images");
            if (imagesObj instanceof List && !((List<?>) imagesObj).isEmpty()) {
                imageSrc = asString(((List<?>) imagesObj).get(0));
            }
            if (imageSrc.isEmpty()) {
                imageSrc = asString(item.get("imageSrc"));
            }
            subtotal += unitPrice * qty;
            if (count > 0) itemsJson.append(",");
            itemsJson.append("{\"productId\":\"").append(escapeJson(productId))
                     .append("\",\"title\":\"").append(escapeJson(title))
                     .append("\",\"qty\":").append(qty)
                     .append(",\"unitPrice\":").append(unitPrice)
                     .append(",\"imageSrc\":\"").append(escapeJson(imageSrc))
                     .append("\"}");
            count++;
        }
        itemsJson.append("]");

        int deliveryFee = subtotal >= 999 ? 0 : 60;
        int total = subtotal + deliveryFee;
        long amountPaise = total * 100L;
        if (amountPaise < 100L) {
            sendJson(exchange, 400, "{\"ok\":false,\"error\":\"Order total must be at least ₹1.\"}");
            return;
        }

        String receipt = "rcpt_" + System.currentTimeMillis() + "_" + UUID.randomUUID().toString().substring(0, 6);
        String rzpReqBody = "{\"amount\":" + amountPaise
                + ",\"currency\":\"INR\""
                + ",\"receipt\":\"" + escapeJson(receipt) + "\""
                + ",\"notes\":{\"customer\":\"" + escapeJson(truncate(name, 100))
                + "\",\"phone\":\"" + escapeJson(truncate(phone, 40)) + "\"}}";

        HttpResponseData rzpResp = callRazorpayApi("POST", "/v1/orders", rzpReqBody);
        if (rzpResp.status < 200 || rzpResp.status >= 300) {
            System.err.println("Razorpay create-order error " + rzpResp.status + ": " + rzpResp.body);
            sendJson(exchange, 502, "{\"ok\":false,\"error\":\"Razorpay rejected order creation. Check API keys and account status.\"}");
            return;
        }

        String rzpOrderId = extractJsonString(rzpResp.body, "id");
        if (rzpOrderId == null || rzpOrderId.trim().isEmpty()) {
            sendJson(exchange, 502, "{\"ok\":false,\"error\":\"Invalid response from Razorpay Orders API\"}");
            return;
        }

        PendingRazorpayOrder pending = new PendingRazorpayOrder();
        pending.razorpayOrderId = rzpOrderId;
        pending.customer = name;
        pending.phone = phone;
        pending.address = address;
        pending.destLat = destLat;
        pending.destLng = destLng;
        pending.destAccuracy = destAccuracy;
        pending.itemsJson = itemsJson.toString();
        pending.subtotal = subtotal;
        pending.deliveryFee = deliveryFee;
        pending.total = total;
        pending.amountPaise = amountPaise;
        pending.createdAtMs = System.currentTimeMillis();
        PENDING_RZP_ORDERS.put(rzpOrderId, pending);

        String keyId = getRazorpayKeyId();
        String respJson = "{\"ok\":true"
                + ",\"orderId\":\"" + escapeJson(rzpOrderId) + "\""
                + ",\"amount\":" + amountPaise
                + ",\"currency\":\"INR\""
                + ",\"keyId\":\"" + escapeJson(keyId) + "\""
                + ",\"mode\":\"" + escapeJson(detectRazorpayMode(keyId)) + "\""
                + ",\"receipt\":\"" + escapeJson(receipt) + "\""
                + ",\"subtotal\":" + subtotal
                + ",\"deliveryFee\":" + deliveryFee
                + ",\"total\":" + total + "}";
        sendJson(exchange, 200, respJson);
    }

    private static void handleRazorpayVerify(HttpExchange exchange) throws IOException {
        if (!"POST".equalsIgnoreCase(exchange.getRequestMethod())) {
            sendJson(exchange, 405, "{\"error\":\"Method not allowed\"}");
            return;
        }
        if (!isRazorpayConfigured()) {
            sendJson(exchange, 503, "{\"ok\":false,\"error\":\"Razorpay is not configured on the server.\"}");
            return;
        }
        String body = new String(readAllBytes(exchange.getRequestBody()), StandardCharsets.UTF_8);
        String rzpOrderId = extractJsonString(body, "razorpay_order_id");
        String rzpPaymentId = extractJsonString(body, "razorpay_payment_id");
        String rzpSignature = extractJsonString(body, "razorpay_signature");

        if (isNullOrEmpty(rzpOrderId) || isNullOrEmpty(rzpPaymentId) || isNullOrEmpty(rzpSignature)) {
            sendJson(exchange, 400, "{\"ok\":false,\"error\":\"Missing Razorpay payment verification fields.\"}");
            return;
        }

        // Verify HMAC-SHA256 signature using constant-time comparison
        String expectedSig;
        try {
            expectedSig = hmacSha256Hex(rzpOrderId + "|" + rzpPaymentId, getRazorpayKeySecret());
        } catch (Exception ex) {
            sendJson(exchange, 500, "{\"ok\":false,\"error\":\"Signature verification error.\"}");
            return;
        }
        byte[] expectedBytes = expectedSig.getBytes(StandardCharsets.UTF_8);
        byte[] providedBytes = rzpSignature.trim().toLowerCase().getBytes(StandardCharsets.UTF_8);
        if (!MessageDigest.isEqual(expectedBytes, providedBytes)) {
            sendJson(exchange, 400, "{\"ok\":false,\"error\":\"Payment signature verification failed.\"}");
            return;
        }

        PendingRazorpayOrder pending = PENDING_RZP_ORDERS.get(rzpOrderId);
        if (pending == null) {
            sendJson(exchange, 404, "{\"ok\":false,\"error\":\"Pending order session expired or not found. Contact support with Payment ID: " + escapeJson(rzpPaymentId) + "\"}");
            return;
        }
        if (pending.completedOrderJson != null) {
            sendJson(exchange, 200, "{\"ok\":true,\"duplicate\":true,\"order\":" + pending.completedOrderJson + "}");
            return;
        }

        // Confirm payment status & method directly with Razorpay API
        String payMethodLabel = "Razorpay Online";
        String paymentStatus = "verified";
        HttpResponseData payResp = callRazorpayApi("GET", "/v1/payments/" + rzpPaymentId, null);
        if (payResp.status >= 200 && payResp.status < 300) {
            try {
                @SuppressWarnings("unchecked")
                Map<String, Object> payObj = (Map<String, Object>) new MiniJsonParser(payResp.body).parse();
                String fetchedOrderId = asString(payObj.get("order_id"));
                String fetchedStatus = asString(payObj.get("status"));
                int fetchedAmount = asInt(payObj.get("amount"), 0);
                String fetchedMethod = asString(payObj.get("method"));
                if (!fetchedOrderId.isEmpty() && !fetchedOrderId.equals(rzpOrderId)) {
                    sendJson(exchange, 400, "{\"ok\":false,\"error\":\"Razorpay order ID mismatch.\"}");
                    return;
                }
                if (fetchedAmount > 0 && fetchedAmount != pending.amountPaise) {
                    sendJson(exchange, 400, "{\"ok\":false,\"error\":\"Razorpay payment amount mismatch.\"}");
                    return;
                }
                if (!fetchedStatus.isEmpty() && !fetchedStatus.equals("captured") && !fetchedStatus.equals("authorized")) {
                    sendJson(exchange, 400, "{\"ok\":false,\"error\":\"Payment not completed (status: " + escapeJson(fetchedStatus) + ").\"}");
                    return;
                }
                if (!fetchedStatus.isEmpty()) {
                    paymentStatus = fetchedStatus;
                }
                payMethodLabel = formatRazorpayMethod(fetchedMethod);
            } catch (Exception ex) {
                System.err.println("Razorpay payment parse warning: " + ex.getMessage());
            }
        } else {
            System.err.println("Razorpay fetch payment warning " + payResp.status + ": " + payResp.body);
        }

        String savedOrderJson = finalizeRazorpayOrder(pending, rzpPaymentId, payMethodLabel, paymentStatus);
        if (savedOrderJson == null) {
            sendJson(exchange, 500, "{\"ok\":false,\"error\":\"Payment verified, but order save failed. Contact support with Payment ID: " + escapeJson(rzpPaymentId) + "\"}");
            return;
        }
        sendJson(exchange, 200, "{\"ok\":true,\"order\":" + savedOrderJson + "}");
    }

    private static void handleRazorpayWebhook(HttpExchange exchange) throws IOException {
        if (!"POST".equalsIgnoreCase(exchange.getRequestMethod())) {
            sendJson(exchange, 405, "{\"error\":\"Method not allowed\"}");
            return;
        }
        String webhookSecret = getRazorpayWebhookSecret();
        if (webhookSecret.isEmpty()) {
            sendJson(exchange, 503, "{\"ok\":false,\"error\":\"RAZORPAY_WEBHOOK_SECRET not configured\"}");
            return;
        }
        String sig = exchange.getRequestHeaders().getFirst("X-Razorpay-Signature");
        String rawBody = new String(readAllBytes(exchange.getRequestBody()), StandardCharsets.UTF_8);
        if (isNullOrEmpty(sig)) {
            sendJson(exchange, 400, "{\"ok\":false,\"error\":\"Missing webhook signature\"}");
            return;
        }
        try {
            String expected = hmacSha256Hex(rawBody, webhookSecret);
            if (!MessageDigest.isEqual(expected.getBytes(StandardCharsets.UTF_8), sig.trim().toLowerCase().getBytes(StandardCharsets.UTF_8))) {
                sendJson(exchange, 400, "{\"ok\":false,\"error\":\"Invalid webhook signature\"}");
                return;
            }
        } catch (Exception ex) {
            sendJson(exchange, 500, "{\"ok\":false,\"error\":\"Webhook verification error\"}");
            return;
        }
        try {
            @SuppressWarnings("unchecked")
            Map<String, Object> root = (Map<String, Object>) new MiniJsonParser(rawBody).parse();
            String event = asString(root.get("event"));
            if ("payment.captured".equals(event) || "order.paid".equals(event)) {
                @SuppressWarnings("unchecked")
                Map<String, Object> payload = root.get("payload") instanceof Map ? (Map<String, Object>) root.get("payload") : null;
                @SuppressWarnings("unchecked")
                Map<String, Object> paymentWrap = (payload != null && payload.get("payment") instanceof Map) ? (Map<String, Object>) payload.get("payment") : null;
                @SuppressWarnings("unchecked")
                Map<String, Object> entity = (paymentWrap != null && paymentWrap.get("entity") instanceof Map) ? (Map<String, Object>) paymentWrap.get("entity") : null;
                if (entity != null) {
                    String rzpOrderId = asString(entity.get("order_id"));
                    String rzpPaymentId = asString(entity.get("id"));
                    if (!rzpOrderId.isEmpty() && rzpPaymentId.startsWith("pay_")) {
                        PendingRazorpayOrder pending = PENDING_RZP_ORDERS.get(rzpOrderId);
                        if (pending != null && pending.completedOrderJson == null) {
                            String method = formatRazorpayMethod(asString(entity.get("method")));
                            finalizeRazorpayOrder(pending, rzpPaymentId, method, "captured");
                        }
                    }
                }
            }
        } catch (Exception ex) {
            System.err.println("Razorpay webhook parse warning: " + ex.getMessage());
        }
        sendJson(exchange, 200, "{\"ok\":true}");
    }

    private static synchronized String finalizeRazorpayOrder(PendingRazorpayOrder pending, String rzpPaymentId, String payMethodLabel, String paymentStatus) throws IOException {
        if (pending.completedOrderJson != null) {
            return pending.completedOrderJson;
        }
        if (!Files.exists(STATE_FILE)) {
            return null;
        }
        String current = new String(Files.readAllBytes(STATE_FILE), StandardCharsets.UTF_8);
        if (PROCESSED_RZP_PAYMENTS.contains(rzpPaymentId) || current.contains("\"payId\":\"" + escapeJson(rzpPaymentId) + "\"")) {
            return pending.completedOrderJson;
        }
        int seq = extractNextOrderSeq(current);
        String nextState = updateOrderSeqInJson(current, seq + 1);
        String createdAt = Instant.now().toString();
        String destLatStr = pending.destLat != null ? String.valueOf(pending.destLat) : "null";
        String destLngStr = pending.destLng != null ? String.valueOf(pending.destLng) : "null";
        String destAccStr = pending.destAccuracy != null ? String.valueOf(Math.round(pending.destAccuracy)) : "null";

        String orderJson = "{"
                + "\"id\":\"ord-" + seq + "\","
                + "\"code\":\"ORD-" + seq + "\","
                + "\"customer\":\"" + escapeJson(pending.customer) + "\","
                + "\"phone\":\"" + escapeJson(pending.phone) + "\","
                + "\"address\":\"" + escapeJson(pending.address) + "\","
                + "\"destLat\":" + destLatStr + ","
                + "\"destLng\":" + destLngStr + ","
                + "\"destAccuracy\":" + destAccStr + ","
                + "\"items\":" + pending.itemsJson + ","
                + "\"subtotal\":" + pending.subtotal + ","
                + "\"deliveryFee\":" + pending.deliveryFee + ","
                + "\"total\":" + pending.total + ","
                + "\"stageIdx\":0,"
                + "\"courierNote\":\"Order received • Assigned to small-batch chocolatier\","
                + "\"sealCode\":\"SEAL-GLD-" + seq + "\","
                + "\"payMethod\":\"" + escapeJson(payMethodLabel) + "\","
                + "\"payId\":\"" + escapeJson(rzpPaymentId) + "\","
                + "\"razorpayOrderId\":\"" + escapeJson(pending.razorpayOrderId) + "\","
                + "\"paymentVerified\":true,"
                + "\"paymentStatus\":\"" + escapeJson(paymentStatus) + "\","
                + "\"createdAt\":\"" + escapeJson(createdAt) + "\""
                + "}";

        String updated = prependToJsonArray(nextState, "orders", orderJson);
        writeStateAtomically(updated.getBytes(StandardCharsets.UTF_8));
        PROCESSED_RZP_PAYMENTS.add(rzpPaymentId);
        pending.completedOrderJson = orderJson;
        return orderJson;
    }

    private static int extractNextOrderSeq(String stateJson) {
        int seq = extractJsonInt(stateJson, "orderSeq");
        if (seq < 4020) seq = 4020;
        Matcher m = Pattern.compile("\"code\"\\s*:\\s*\"ORD-(\\d+)\"").matcher(stateJson);
        while (m.find()) {
            try {
                int num = Integer.parseInt(m.group(1));
                if (num >= seq) seq = num + 1;
            } catch (NumberFormatException ignored) {}
        }
        return seq;
    }

    private static String updateOrderSeqInJson(String stateJson, int nextSeq) {
        Pattern p = Pattern.compile("\"orderSeq\"\\s*:\\s*\\d+");
        Matcher m = p.matcher(stateJson);
        if (m.find()) {
            return stateJson.substring(0, m.start()) + "\"orderSeq\":" + nextSeq + stateJson.substring(m.end());
        }
        return stateJson;
    }

    private static String formatRazorpayMethod(String method) {
        if (method == null || method.trim().isEmpty()) return "Razorpay Online";
        String m = method.trim().toLowerCase();
        if ("upi".equals(m)) return "Razorpay • UPI";
        if ("card".equals(m)) return "Razorpay • Card";
        if ("netbanking".equals(m)) return "Razorpay • NetBanking";
        if ("wallet".equals(m)) return "Razorpay • Wallet";
        if ("emi".equals(m)) return "Razorpay • EMI";
        if ("paylater".equals(m)) return "Razorpay • Pay Later";
        return "Razorpay • " + method.toUpperCase();
    }

    private static class HttpResponseData {
        int status;
        String body;
        HttpResponseData(int status, String body) {
            this.status = status;
            this.body = body;
        }
    }

    private static HttpResponseData callRazorpayApi(String method, String path, String jsonBody) throws IOException {
        URL url = new URL("https://api.razorpay.com" + path);
        HttpURLConnection conn = (HttpURLConnection) url.openConnection();
        conn.setRequestMethod(method);
        conn.setConnectTimeout(15000);
        conn.setReadTimeout(20000);
        String auth = getRazorpayKeyId() + ":" + getRazorpayKeySecret();
        String basic = Base64.getEncoder().encodeToString(auth.getBytes(StandardCharsets.UTF_8));
        conn.setRequestProperty("Authorization", "Basic " + basic);
        conn.setRequestProperty("Accept", "application/json");
        if (jsonBody != null) {
            conn.setDoOutput(true);
            conn.setRequestProperty("Content-Type", "application/json; charset=utf-8");
            byte[] bytes = jsonBody.getBytes(StandardCharsets.UTF_8);
            conn.setFixedLengthStreamingMode(bytes.length);
            try (OutputStream os = conn.getOutputStream()) {
                os.write(bytes);
            }
        }
        int status = conn.getResponseCode();
        InputStream is = status >= 400 ? conn.getErrorStream() : conn.getInputStream();
        String body = "";
        if (is != null) {
            try {
                body = new String(readAllBytes(is), StandardCharsets.UTF_8);
            } finally {
                is.close();
            }
        }
        return new HttpResponseData(status, body);
    }

    private static String hmacSha256Hex(String data, String secret) throws Exception {
        Mac mac = Mac.getInstance("HmacSHA256");
        mac.init(new SecretKeySpec(secret.getBytes(StandardCharsets.UTF_8), "HmacSHA256"));
        byte[] digest = mac.doFinal(data.getBytes(StandardCharsets.UTF_8));
        StringBuilder sb = new StringBuilder(digest.length * 2);
        for (byte b : digest) {
            sb.append(String.format("%02x", b & 0xff));
        }
        return sb.toString();
    }

    private static boolean isNullOrEmpty(String s) {
        return s == null || s.trim().isEmpty();
    }

    private static String truncate(String s, int maxLen) {
        if (s == null) return "";
        return s.length() <= maxLen ? s : s.substring(0, maxLen);
    }

    private static String asString(Object o) {
        return o == null ? "" : String.valueOf(o);
    }

    private static int asInt(Object o, int fallback) {
        if (o instanceof Number) return ((Number) o).intValue();
        if (o instanceof String) {
            try { return (int) Math.round(Double.parseDouble(((String) o).trim())); } catch (NumberFormatException ignored) {}
        }
        return fallback;
    }

    private static Double asDouble(Object o) {
        if (o instanceof Number) {
            double d = ((Number) o).doubleValue();
            return (Double.isNaN(d) || Double.isInfinite(d)) ? null : d;
        }
        if (o instanceof String) {
            String s = ((String) o).trim();
            if (s.isEmpty()) return null;
            try {
                double d = Double.parseDouble(s);
                return (Double.isNaN(d) || Double.isInfinite(d)) ? null : d;
            } catch (NumberFormatException ignored) {}
        }
        return null;
    }

    // Minimal zero-dependency JSON parser (Java 8 compatible)
    private static class MiniJsonParser {
        private final String s;
        private int i;

        MiniJsonParser(String s) {
            this.s = s;
            this.i = 0;
        }

        Object parse() {
            skipWs();
            Object v = parseValue();
            return v;
        }

        private void skipWs() {
            while (i < s.length()) {
                char c = s.charAt(i);
                if (c == ' ' || c == '\t' || c == '\r' || c == '\n') i++;
                else break;
            }
        }

        private Object parseValue() {
            skipWs();
            if (i >= s.length()) throw new IllegalArgumentException("Unexpected end of JSON");
            char c = s.charAt(i);
            if (c == '{') return parseObject();
            if (c == '[') return parseArray();
            if (c == '"') return parseString();
            if (c == 't') return parseLiteral("true", Boolean.TRUE);
            if (c == 'f') return parseLiteral("false", Boolean.FALSE);
            if (c == 'n') return parseLiteral("null", null);
            return parseNumber();
        }

        private Map<String, Object> parseObject() {
            Map<String, Object> map = new LinkedHashMap<>();
            i++; // {
            skipWs();
            if (i < s.length() && s.charAt(i) == '}') { i++; return map; }
            while (i < s.length()) {
                skipWs();
                String key = parseString();
                skipWs();
                if (i >= s.length() || s.charAt(i) != ':') throw new IllegalArgumentException("Expected :");
                i++;
                Object val = parseValue();
                map.put(key, val);
                skipWs();
                if (i < s.length() && s.charAt(i) == ',') { i++; continue; }
                if (i < s.length() && s.charAt(i) == '}') { i++; return map; }
                throw new IllegalArgumentException("Expected , or }");
            }
            throw new IllegalArgumentException("Unclosed object");
        }

        private List<Object> parseArray() {
            List<Object> list = new ArrayList<>();
            i++; // [
            skipWs();
            if (i < s.length() && s.charAt(i) == ']') { i++; return list; }
            while (i < s.length()) {
                list.add(parseValue());
                skipWs();
                if (i < s.length() && s.charAt(i) == ',') { i++; continue; }
                if (i < s.length() && s.charAt(i) == ']') { i++; return list; }
                throw new IllegalArgumentException("Expected , or ]");
            }
            throw new IllegalArgumentException("Unclosed array");
        }

        private String parseString() {
            if (s.charAt(i) != '"') throw new IllegalArgumentException("Expected \"");
            i++;
            StringBuilder sb = new StringBuilder();
            while (i < s.length()) {
                char c = s.charAt(i++);
                if (c == '"') return sb.toString();
                if (c == '\\') {
                    if (i >= s.length()) throw new IllegalArgumentException("Unclosed escape");
                    char e = s.charAt(i++);
                    switch (e) {
                        case '"': sb.append('"'); break;
                        case '\\': sb.append('\\'); break;
                        case '/': sb.append('/'); break;
                        case 'b': sb.append('\b'); break;
                        case 'f': sb.append('\f'); break;
                        case 'n': sb.append('\n'); break;
                        case 'r': sb.append('\r'); break;
                        case 't': sb.append('\t'); break;
                        case 'u':
                            if (i + 4 > s.length()) throw new IllegalArgumentException("Bad unicode escape");
                            int code = Integer.parseInt(s.substring(i, i + 4), 16);
                            sb.append((char) code);
                            i += 4;
                            break;
                        default: sb.append(e);
                    }
                } else {
                    sb.append(c);
                }
            }
            throw new IllegalArgumentException("Unclosed string");
        }

        private Object parseLiteral(String lit, Object val) {
            if (s.startsWith(lit, i)) {
                i += lit.length();
                return val;
            }
            throw new IllegalArgumentException("Invalid literal at " + i);
        }

        private Number parseNumber() {
            int start = i;
            if (s.charAt(i) == '-') i++;
            while (i < s.length() && Character.isDigit(s.charAt(i))) i++;
            boolean isFloat = false;
            if (i < s.length() && s.charAt(i) == '.') {
                isFloat = true;
                i++;
                while (i < s.length() && Character.isDigit(s.charAt(i))) i++;
            }
            if (i < s.length() && (s.charAt(i) == 'e' || s.charAt(i) == 'E')) {
                isFloat = true;
                i++;
                if (i < s.length() && (s.charAt(i) == '+' || s.charAt(i) == '-')) i++;
                while (i < s.length() && Character.isDigit(s.charAt(i))) i++;
            }
            String num = s.substring(start, i);
            if (num.isEmpty()) throw new IllegalArgumentException("Expected number at " + start);
            if (isFloat) return Double.parseDouble(num);
            try { return Long.parseLong(num); } catch (NumberFormatException ex) { return Double.parseDouble(num); }
        }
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
        if (s == null) return "";
        return s.replace("\\", "\\\\")
                .replace("\"", "\\\"")
                .replace("\n", "\\n")
                .replace("\r", "\\r")
                .replace("\t", "\\t");
    }
}
