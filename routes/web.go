package routes

import (
	"net/http"

	"go.laravel.com/config"
	"go.laravel.com/routing"
	"go.laravel.com/web"

	"app/handlers/tasks"
	"app/handlers/welcome"
)

func Web(route *routing.Router, cfg *config.Config) {
	route.Get("/", welcome.Show)

	route.Get("/tasks", tasks.Index).Name("tasks.index")
	route.Post("/tasks", tasks.Store).Name("tasks.store")
	route.Patch("/tasks/{task}", tasks.Toggle).Name("tasks.toggle")
	route.Delete("/tasks/{task}", tasks.Destroy).Name("tasks.destroy")

	route.Fallback(func(*web.Request) *web.Response {
		return web.Abort(http.StatusNotFound)
	})
}
