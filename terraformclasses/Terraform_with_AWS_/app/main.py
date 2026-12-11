from fastapi import FastAPI, HTTPException
app = FastAPI(title="Terraform Multi-Cloud API")

@app.get("/")
def home(): return {"message": "Welcome to Terraform FastAPI"}

@app.get("/health")
def health(): return {"status": "healthy"}

@app.get("/add")
def add(a: float, b: float): return {"result": a+b}

@app.get("/subtract")
def subtract(a: float, b: float): return {"result": a-b}

@app.get("/multiply")
def multiply(a: float, b: float): return {"result": a*b}

@app.get("/divide")
def divide(a: float, b: float):
    if b == 0: raise HTTPException(400, "Cannot divide by zero")
    return {"result": a/b}
