package main

import (
	"database/sql"
	"fmt"
	"log"
	"net/http"
	"os"
	"strings"
	"time"

	"github.com/joho/godotenv"

	"github.com/gin-contrib/cors"
	"github.com/gin-gonic/gin"
	_ "github.com/lib/pq"

	"github.com/golang-jwt/jwt/v5"
	"golang.org/x/crypto/bcrypt"
)

var db *sql.DB
var jwtSecret []byte

func generateJWT(userID int) (string, error) {
	token := jwt.NewWithClaims(jwt.SigningMethodHS256, jwt.MapClaims{
		"user_id": userID,
		"exp":     time.Now().Add(time.Hour * 24).Unix(),
	})

	return token.SignedString(jwtSecret)
}

func main() {

	err := godotenv.Load()
	if err != nil {
		log.Println(".env file not found")
	}

	connStr := os.Getenv("DATABASE_URL")
	if connStr == "" {
		log.Fatal("DATABASE_URL not set")
	}

	jwtSecret = []byte(os.Getenv("JWT_SECRET"))
	if len(jwtSecret) == 0 {
		log.Fatal("JWT_SECRET not set")
	}
	var err2 error
	db, err2 = sql.Open("postgres", connStr)
	if err2 != nil {
		log.Fatal("Failed to connect to DB:", err2)
	}

	err2 = db.Ping()
	if err2 != nil {
		log.Fatal("DB not reachable:", err2)
	}

	fmt.Println("Database connected successfully")
	r := gin.Default()

	// ✅ FIXED CORS CONFIGURATION (IMPORTANT FOR FLUTTER WEB)
	r.Use(cors.New(cors.Config{
		AllowOrigins:     []string{"*"},
		AllowMethods:     []string{"GET", "POST", "PUT", "DELETE", "OPTIONS"},
		AllowHeaders:     []string{"Origin", "Content-Type", "Authorization"},
		ExposeHeaders:    []string{"Content-Length"},
		AllowCredentials: false,
		MaxAge:           12 * time.Hour,
	}))

	// TEST ROUTE
	r.GET("/test", func(c *gin.Context) {
		c.JSON(http.StatusOK, gin.H{
			"message": "Server running",
		})
	})

	// AUTH
	r.POST("/register", register)
	r.POST("/login", login)

	// PROTECTED ROUTES
	protected := r.Group("/")
	protected.Use(authMiddleware())

	protected.GET("/users", getUsers)
	protected.POST("/clients", createClient)
	protected.GET("/clients", getClients)
	protected.DELETE("/clients/:id", deleteClient)

	protected.GET("/dashboard/summary", dashboardSummary)
	protected.GET("/dashboard/payment-status", dashboardPaymentStatus)
	protected.GET("/dashboard/client-status", dashboardClientStatus)
	protected.PUT("/clients/:id", updateClient)
	protected.GET("/dashboard/budget-distribution", dashboardBudgetDistribution)

	r.SetTrustedProxies(nil)

	port := os.Getenv("PORT")
	if port == "" {
		port = "8080"
	}

	r.Run(":" + port)
}

func register(c *gin.Context) {

	var input struct {
		Email    string `json:"email"`
		Password string `json:"password"`
	}

	if err := c.ShouldBindJSON(&input); err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": "Invalid input"})
		return
	}

	hashedPassword, err := bcrypt.GenerateFromPassword([]byte(input.Password), bcrypt.DefaultCost)
	if err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": "Could not hash password"})
		return
	}

	query := `
	INSERT INTO users (email, password)
	VALUES ($1, $2)
	RETURNING id;
	`

	var userID int
	err = db.QueryRow(query, input.Email, string(hashedPassword)).Scan(&userID)
	if err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": "User already exists"})
		return
	}

	c.JSON(http.StatusOK, gin.H{
		"message": "User registered",
		"user_id": userID,
	})
}

func login(c *gin.Context) {

	var input struct {
		Email    string `json:"email"`
		Password string `json:"password"`
	}

	if err := c.ShouldBindJSON(&input); err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": "Invalid input"})
		return
	}

	var storedPassword string
	var userID int

	err := db.QueryRow(
		"SELECT id, password FROM users WHERE email=$1",
		input.Email,
	).Scan(&userID, &storedPassword)

	if err != nil {
		c.JSON(http.StatusUnauthorized, gin.H{"error": "Invalid credentials"})
		return
	}

	err = bcrypt.CompareHashAndPassword([]byte(storedPassword), []byte(input.Password))
	if err != nil {
		c.JSON(http.StatusUnauthorized, gin.H{"error": "Invalid credentials"})
		return
	}

	// JWT TOKEN
	token := jwt.NewWithClaims(jwt.SigningMethodHS256, jwt.MapClaims{
		"user_id": userID,
		"exp":     time.Now().Add(time.Hour * 24).Unix(),
	})

	tokenString, err := token.SignedString(jwtSecret)
	if err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": "Token error"})
		return
	}

	c.JSON(http.StatusOK, gin.H{
		"token": tokenString,
	})
}

func authMiddleware() gin.HandlerFunc {
	return func(c *gin.Context) {

		authHeader := c.GetHeader("Authorization")

		if authHeader == "" {
			c.JSON(http.StatusUnauthorized, gin.H{"error": "Missing token"})
			c.Abort()
			return
		}

		// REMOVE "Bearer "
		tokenString := strings.TrimPrefix(authHeader, "Bearer ")

		token, err := jwt.Parse(tokenString, func(token *jwt.Token) (interface{}, error) {

			if _, ok := token.Method.(*jwt.SigningMethodHMAC); !ok {
				return nil, fmt.Errorf("unexpected signing method")
			}

			return jwtSecret, nil
		})

		if err != nil || !token.Valid {
			c.JSON(http.StatusUnauthorized, gin.H{"error": "Invalid token"})
			c.Abort()
			return
		}

		claims := token.Claims.(jwt.MapClaims)

		userIDFloat := claims["user_id"].(float64)
		userID := int(userIDFloat)

		c.Set("user_id", userID)

		c.Next()
	}
}

func getUsers(c *gin.Context) {

	rows, err := db.Query("SELECT id, email, created_at FROM users")
	if err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": "DB error"})
		return
	}
	defer rows.Close()

	var users []gin.H

	for rows.Next() {

		var id int
		var email string
		var createdAt string

		rows.Scan(&id, &email, &createdAt)

		users = append(users, gin.H{
			"id":         id,
			"email":      email,
			"created_at": createdAt,
		})
	}

	c.JSON(http.StatusOK, users)
}

func createClient(c *gin.Context) {

	userID := c.GetInt("user_id")

	var input struct {
		BusinessName  string `json:"business_name"`
		MonthlyBudget int    `json:"monthly_budget"`
		Status        string `json:"status"`
		PaymentStatus string `json:"payment_status"`
	}

	if err := c.ShouldBindJSON(&input); err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": "Invalid input"})
		return
	}

	query := `
	INSERT INTO clients (user_id, business_name, monthly_budget, status, payment_status)
	VALUES ($1, $2, $3, $4, $5)
	RETURNING id;
	`

	var clientID int

	err := db.QueryRow(
		query,
		userID,
		input.BusinessName,
		input.MonthlyBudget,
		input.Status,
		input.PaymentStatus,
	).Scan(&clientID)

	if err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": "DB error"})
		return
	}

	c.JSON(http.StatusOK, gin.H{
		"client_id": clientID,
	})
}

func getClients(c *gin.Context) {

	userID := c.GetInt("user_id")

	rows, err := db.Query(
		"SELECT id, business_name, monthly_budget, status, payment_status FROM clients WHERE user_id=$1",
		userID,
	)

	if err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": "DB error"})
		return
	}

	defer rows.Close()

	var clients []gin.H

	for rows.Next() {

		var id int
		var name string
		var budget int
		var status string
		var payment string

		rows.Scan(&id, &name, &budget, &status, &payment)

		clients = append(clients, gin.H{
			"id":             id,
			"business_name":  name,
			"monthly_budget": budget,
			"status":         status,
			"payment_status": payment,
		})
	}

	c.JSON(http.StatusOK, clients)
}

func deleteClient(c *gin.Context) {

	userID := c.GetInt("user_id")
	clientID := c.Param("id")

	result, err := db.Exec(
		"DELETE FROM clients WHERE id=$1 AND user_id=$2",
		clientID,
		userID,
	)

	if err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": "DB error"})
		return
	}

	rowsAffected, _ := result.RowsAffected()

	if rowsAffected == 0 {
		c.JSON(http.StatusUnauthorized, gin.H{"error": "Not allowed"})
		return
	}

	c.JSON(http.StatusOK, gin.H{
		"message": "Client deleted",
	})
}
func updateClient(c *gin.Context) {
	userID := c.GetInt("user_id")
	clientID := c.Param("id")

	var input struct {
		BusinessName  string `json:"business_name"`
		MonthlyBudget int    `json:"monthly_budget"`
		Status        string `json:"status"`
		PaymentStatus string `json:"payment_status"`
	}

	if err := c.ShouldBindJSON(&input); err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": "Invalid input"})
		return
	}

	result, err := db.Exec(
		`UPDATE clients
		 SET business_name=$1, monthly_budget=$2, status=$3, payment_status=$4
		 WHERE id=$5 AND user_id=$6`,
		input.BusinessName,
		input.MonthlyBudget,
		input.Status,
		input.PaymentStatus,
		clientID,
		userID,
	)

	if err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": "DB error"})
		return
	}

	rowsAffected, _ := result.RowsAffected()
	if rowsAffected == 0 {
		c.JSON(http.StatusUnauthorized, gin.H{"error": "Not allowed"})
		return
	}

	c.JSON(http.StatusOK, gin.H{
		"message": "Client updated",
	})
}

func dashboardSummary(c *gin.Context) {

	userID := c.GetInt("user_id")

	var totalClients int
	var totalBudget int

	err := db.QueryRow(
		"SELECT COUNT(*), COALESCE(SUM(monthly_budget),0) FROM clients WHERE user_id=$1",
		userID,
	).Scan(&totalClients, &totalBudget)

	if err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": "DB error"})
		return
	}

	c.JSON(http.StatusOK, gin.H{
		"total_clients": totalClients,
		"total_budget":  totalBudget,
	})
}

func dashboardPaymentStatus(c *gin.Context) {

	userID := c.GetInt("user_id")

	rows, err := db.Query(
		"SELECT payment_status, COUNT(*) FROM clients WHERE user_id=$1 GROUP BY payment_status",
		userID,
	)

	if err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": "DB error"})
		return
	}

	defer rows.Close()

	statusMap := make(map[string]int)

	for rows.Next() {

		var status string
		var count int

		rows.Scan(&status, &count)

		statusMap[status] = count
	}

	c.JSON(http.StatusOK, statusMap)
}

func dashboardClientStatus(c *gin.Context) {

	userID := c.GetInt("user_id")

	rows, err := db.Query(
		"SELECT status, COUNT(*) FROM clients WHERE user_id=$1 GROUP BY status",
		userID,
	)

	if err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": "DB error"})
		return
	}

	defer rows.Close()

	statusMap := make(map[string]int)

	for rows.Next() {

		var status string
		var count int

		rows.Scan(&status, &count)

		statusMap[status] = count
	}

	c.JSON(http.StatusOK, statusMap)
}
func dashboardBudgetDistribution(c *gin.Context) {
	userID := c.GetInt("user_id")

	rows, err := db.Query(
		`SELECT business_name, monthly_budget
		 FROM clients
		 WHERE user_id=$1
		 ORDER BY monthly_budget DESC`,
		userID,
	)

	if err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": "DB error"})
		return
	}
	defer rows.Close()

	var data []gin.H

	for rows.Next() {
		var name string
		var budget int

		err := rows.Scan(&name, &budget)
		if err != nil {
			continue
		}

		data = append(data, gin.H{
			"business_name":  name,
			"monthly_budget": budget,
		})
	}

	c.JSON(http.StatusOK, data)
}
