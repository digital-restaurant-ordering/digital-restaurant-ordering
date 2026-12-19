export const notFound = (req, res) => {
    res.status(404).json({
        success: false,
        message: `Route not found: ${req.method} ${req.originalUrl}`
    });
};

export const errorHandler = (error, req, res, next) => {
    if (res.headersSent) {
        return next(error);
    }

    const candidateStatus = Number(error?.status ?? error?.statusCode);
    const status = Number.isInteger(candidateStatus) && candidateStatus >= 400 && candidateStatus <= 599
        ? candidateStatus
        : 500;

    if (status >= 500) {
        console.error("Request failed:", error);
    }

    return res.status(status).json({
        success: false,
        message: status >= 500
            ? "Internal server error"
            : (typeof error?.message === "string" ? error.message : "Request failed.")
    });
};
