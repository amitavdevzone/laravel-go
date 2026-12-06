package tasks

import (
	"go.laravel.com/db"
	"go.laravel.com/inertia"
	"go.laravel.com/model"
	"go.laravel.com/validation"
	"go.laravel.com/validation/rule"
	"go.laravel.com/web"

	"app/models"
)

type newTask struct {
	Title string `json:"title"`
}

func (f *newTask) Rules() validation.Rules {
	return validation.For(f,
		rule.Field(&f.Title, rule.Required, rule.Max(255)),
	)
}

// Index lists every task, newest first.
func Index(r *web.Request) *web.Response {
	tasks, err := model.Query[models.Task]().OrderByDesc("id").Get(r)
	if err != nil {
		return web.Fail(err)
	}

	return inertia.Render("Tasks", inertia.Props{"tasks": tasks})
}

// Store creates a task.
func Store(r *web.Request) *web.Response {
	form, err := r.Validate[newTask]()
	if err != nil {
		return web.Fail(err)
	}

	task := models.Task{Title: form.Title}
	if err := model.Create(r, &task); err != nil {
		return web.Fail(err)
	}

	return web.RedirectRoute("tasks.index")
}

// Toggle flips a task between done and not done.
func Toggle(r *web.Request) *web.Response {
	task, err := model.FromRoute[models.Task](r, "task")
	if err != nil {
		return web.Fail(err)
	}

	if err := model.Update(r, &task, db.Values{"completed": !task.Completed}); err != nil {
		return web.Fail(err)
	}

	return web.RedirectRoute("tasks.index")
}

// Destroy deletes a task.
func Destroy(r *web.Request) *web.Response {
	task, err := model.FromRoute[models.Task](r, "task")
	if err != nil {
		return web.Fail(err)
	}

	if err := model.Delete(r, &task); err != nil {
		return web.Fail(err)
	}

	return web.RedirectRoute("tasks.index")
}
