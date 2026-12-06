import { Head, router, useForm } from '@inertiajs/react';
import type { FormEvent } from 'react';

interface Task {
    id: number;
    title: string;
    completed: boolean;
}

interface Props {
    tasks: Task[];
}

export default function Tasks({ tasks }: Props) {
    const { data, setData, post, processing, errors, reset } = useForm({
        title: '',
    });

    function add(event: FormEvent) {
        event.preventDefault();
        post('/tasks', { onSuccess: () => reset() });
    }

    function toggle(task: Task) {
        router.patch(`/tasks/${task.id}`, {}, { preserveScroll: true });
    }

    function remove(task: Task) {
        if (window.confirm(`Delete "${task.title}"?`)) {
            router.delete(`/tasks/${task.id}`, { preserveScroll: true });
        }
    }

    return (
        <>
            <Head title="Tasks" />
            <div className="flex min-h-screen justify-center bg-[#fdfdfc] px-6 py-16 text-[#1b1b18]">
                <main className="w-full max-w-lg">
                    <h1 className="mb-6 text-2xl font-semibold">Tasks</h1>

                    <form onSubmit={add} className="mb-1 flex gap-2">
                        <input
                            type="text"
                            value={data.title}
                            onChange={(e) => setData('title', e.target.value)}
                            placeholder="What needs doing?"
                            autoFocus
                            className="flex-1 rounded-md border border-[#1b1b18]/20 px-3 py-2 text-sm outline-none focus:border-[#F53003]"
                        />
                        <button
                            type="submit"
                            disabled={processing}
                            className="rounded-md bg-[#1b1b18] px-4 py-2 text-sm font-medium text-white hover:bg-black disabled:opacity-50"
                        >
                            Add
                        </button>
                    </form>
                    <p className="mb-6 h-5 text-sm text-[#F53003]">{errors.title}</p>

                    {tasks.length === 0 ? (
                        <p className="text-sm text-[#706f6c]">No tasks yet. Add one above.</p>
                    ) : (
                        <ul className="divide-y divide-[#1b1b18]/10 rounded-md border border-[#1b1b18]/10">
                            {tasks.map((task) => (
                                <li key={task.id} className="flex items-center gap-3 px-4 py-3">
                                    <input
                                        type="checkbox"
                                        checked={task.completed}
                                        onChange={() => toggle(task)}
                                        aria-label={`Mark "${task.title}" as done`}
                                        className="size-4 cursor-pointer accent-[#F53003]"
                                    />
                                    <span
                                        className={`flex-1 text-sm ${task.completed ? 'text-[#706f6c] line-through' : ''}`}
                                    >
                                        {task.title}
                                    </span>
                                    <button
                                        type="button"
                                        onClick={() => remove(task)}
                                        aria-label={`Delete "${task.title}"`}
                                        title="Delete"
                                        className="rounded p-1 text-[#706f6c] hover:bg-[#F53003]/10 hover:text-[#F53003]"
                                    >
                                        <svg
                                            viewBox="0 0 24 24"
                                            className="size-5"
                                            fill="none"
                                            stroke="currentColor"
                                            strokeWidth="1.8"
                                            strokeLinecap="round"
                                            strokeLinejoin="round"
                                        >
                                            <path d="M3 6h18" />
                                            <path d="M8 6V4h8v2" />
                                            <path d="M19 6l-1 14H6L5 6" />
                                            <path d="M10 11v6M14 11v6" />
                                        </svg>
                                    </button>
                                </li>
                            ))}
                        </ul>
                    )}
                </main>
            </div>
        </>
    );
}
